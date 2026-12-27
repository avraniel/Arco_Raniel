"""Read-only Linux metrics stream. Missing sensors are reported as null."""
import json
from pathlib import Path
import time


def cpu():
    fields = list(map(int, Path('/proc/stat').read_text().splitlines()[0].split()[1:9]))
    return sum(fields), sum(fields[3:5])


def temperature():
    for zone in Path('/sys/class/thermal').glob('thermal_zone*'):
        try:
            if (zone / 'type').read_text().strip() in ('x86_pkg_temp', 'cpu-thermal', 'cpu_thermal'):
                return round(int((zone / 'temp').read_text()) / 1000)
        except (OSError, ValueError):
            continue
    for hw in Path('/sys/class/hwmon').glob('hwmon*'):
        try:
            if (hw / 'name').read_text().strip() in ('coretemp', 'k10temp', 'zenpower'):
                return round(int((hw / 'temp1_input').read_text()) / 1000)
        except (OSError, ValueError):
            continue
    return None


def network():
    received = sent = 0
    for line in Path('/proc/net/dev').read_text().splitlines()[2:]:
        name, values = line.split(':', 1)
        if name.strip() == 'lo':
            continue
        fields = list(map(int, values.split()))
        received += fields[0]
        sent += fields[8]
    return received, sent


def processor():
    for line in Path('/proc/cpuinfo').read_text(errors='ignore').splitlines():
        if line.lower().startswith(('model name', 'hardware')):
            return line.split(':', 1)[-1].strip()
    return 'CPU'


def graphics():
    for device in Path('/sys/class/drm').glob('card[0-9]/device'):
        try:
            name = (device / 'product_name').read_text().strip()
            if name:
                break
        except OSError:
            name = ''
        try:
            info = dict(line.split('=', 1) for line in (device / 'uevent').read_text().splitlines() if '=' in line)
            vendor = info.get('PCI_ID', '').split(':')[0]
            name = {'1002': 'AMD Radeon', '10de': 'NVIDIA GeForce', '8086': 'Intel Graphics'}.get(vendor, 'Graphics device')
            break
        except OSError:
            continue
    else:
        name = None
        device = None
    load = None
    if device:
        try:
            load = int((device / 'gpu_busy_percent').read_text().strip())
        except (OSError, ValueError):
            pass
    return name, load


if __name__ == '__main__':
    total, idle = cpu()
    time.sleep(0.18)
    rx, tx = network()
    cpu_name = processor()
    gpu_name, _ = graphics()
    while True:
        new_total, new_idle = cpu()
        usage = 100 * (1 - (new_idle - idle) / max(1, new_total - total))
        total, idle = new_total, new_idle
        memory = {line.split(':')[0]: int(line.split()[1])
                  for line in Path('/proc/meminfo').read_text().splitlines()}
        capacity = memory['MemTotal']
        used = capacity - memory['MemAvailable']
        new_rx, new_tx = network()
        gpu_name, gpu_load = graphics()
        print(json.dumps(dict(cpu=round(max(0, min(100, usage))), temp=temperature(),
                              ram=round(100 * used / capacity), gib=round(used / 1048576, 1),
                              total_gib=round(capacity / 1048576, 1), free_gib=round(memory['MemAvailable'] / 1048576, 1),
                              swap_used=round((memory.get('SwapTotal', 0) - memory.get('SwapFree', 0)) / 1048576, 1),
                              swap_total=round(memory.get('SwapTotal', 0) / 1048576, 1),
                              cpu_name=cpu_name, gpu_name=gpu_name, gpu=gpu_load,
                              down=max(0, int((new_rx - rx) / 1.5)), up=max(0, int((new_tx - tx) / 1.5)))),
              flush=True)
        rx, tx = new_rx, new_tx
        time.sleep(1.5)
