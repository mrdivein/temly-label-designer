import sys, os, socket, threading, time, base64, subprocess
sys.path.insert(0, os.getcwd())
from labelapp.services import printer_service as ps, cups
got = {}
def serve(n):
    s = socket.create_server(("127.0.0.1", 9100)); s.settimeout(60)
    for i in range(n):
        c, _ = s.accept(); c.settimeout(8); d = b""
        try:
            while (b := c.recv(65536)): d += b
        except TimeoutError: pass
        c.close(); got[i] = d
t = threading.Thread(target=serve, args=(1,)); t.start(); time.sleep(.5)
subprocess.run(["sudo","lpadmin","-p","Godex_EZ530_","-D","Godex EZ530+","-E","-v","socket://127.0.0.1:9100","-m","drv:///sample.drv/zebra.ppd"])
print("PRINTERS", ps.enum_printers()); print("INFO", ps.printer_info("Godex_EZ530_"))
z = b"^XA^FO0,0^GFA,100000,100000,100," + b"0F" * 100000 + b"^FS^XZ\r\n"
ps.raw_print("Godex_EZ530_", z); t.join(); print("RAW IDENTICAL", got[0] == z, len(got[0]))
from labelapp.services.print_service import PrintService
import json
cfg = json.load(open("templates/Hang_Tag_56x83_Thermal.json"))
subprocess.run(["sudo","lpadmin","-p","Office","-E","-v","socket://127.0.0.1:9101","-m","drv:///sample.drv/generic.ppd"])
try:
    print("DRIVER", PrintService().print_cfg(cfg, "Office", route="driver")); print("QUEUE", subprocess.run(["lpstat","-o","Office"],capture_output=True,text=True).stdout)
except Exception as e: print("DRIVER ERROR", e)
for w in ("queue","list"):
    try: ps.open_printer_window(w, "Godex_EZ530_"); print("WINDOW", w, "ok")
    except Exception as e: print("WINDOW", w, e)
time.sleep(4); subprocess.run(["screencapture","-x","/tmp/w.png"]); subprocess.run(["osascript","-e",'quit app "System Settings"'])
p = subprocess.Popen([sys.executable, "-m", "labelapp"]); time.sleep(14)
subprocess.run(["screencapture","-x","/tmp/app.png"]); p.kill()
for n in ("w","app"):
    subprocess.run(["sips","-Z","1300","-s","format","jpeg","-s","formatOptions","60",f"/tmp/{n}.png","--out",f"/tmp/{n}.jpg"],stdout=subprocess.DEVNULL)
    s = base64.b64encode(open(f"/tmp/{n}.jpg","rb").read()).decode(); print("B64START", n)
    for i in range(0, len(s), 180): print(s[i:i+180])
    print("B64END", flush=True)
