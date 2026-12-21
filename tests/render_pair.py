"""Render both real templates for namespace integration tests."""
from pathlib import Path
from jinja2 import Environment, FileSystemLoader, StrictUndefined
import sys

source = Path(__file__).resolve().parents[1] / '17-High-Availability/pair'
engine = Environment(loader=FileSystemLoader(source), undefined=StrictUndefined)
for i in (1, 2):
    for file in ('haproxy.cfg', 'keepalived.conf'):
        config = engine.get_template(file + '.j2').render(
            namespace_test=True, local_ip=f'10.77.0.{i}', peer_ip=f'10.77.0.{3-i}', priority=150 if i == 1 else 100,
            ha_vip='10.77.0.20', ha_prefix=24, ha_interface='eth0')
        (Path(sys.argv[1])/f'{i}-{file}').write_text(config+'\n')
