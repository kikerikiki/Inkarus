import subprocess, json, numpy as np, sys
d=json.load(open('messung.json')); sr=int(d['mix_rate'])
out={}
for s in ["intro","welt1","welt2","welt3","welt4","finale"]:
    j=json.load(open(f'../auftrag/musik/{s}.json'))
    raw=subprocess.run(['ffmpeg','-v','error','-i',f'../auftrag/musik/{s}.ogg','-f','f32le','-ac','2','-ar',str(sr),'-'],capture_output=True).stdout
    x=np.frombuffer(raw,dtype=np.float32).reshape(-1,2); n=len(x); lo=int(round(j['loop_offset_s']*sr))
    cap=np.frombuffer(open(f'seam_{s}.f32','rb').read(),dtype=np.float32).reshape(-1,2)
    # erwartet: ab Position length-1.0 s bis Ende, dann ab loop_offset weiter
    tail=x[n-sr:]
    loop=x[lo:lo+3*sr]
    exp=np.concatenate([tail,loop])
    # Start im Mitschnitt finden: Kreuzkorrelation der ersten 0,3 s des Erwarteten (Mitschnitt kann Stille davor haben)
    ref=exp[:int(0.3*sr),0]
    # erste Position mit Signal
    nz=np.argmax(np.abs(cap[:,0])>1e-4)
    best=None
    for off in range(max(0,nz-2000), nz+4000):
        seg=cap[off:off+len(ref),0]
        if len(seg)<len(ref): break
        e=np.mean((seg-ref)**2)
        if best is None or e<best[0]: best=(e,off)
    off=best[1]
    L=min(len(cap)-off,len(exp))
    c=cap[off:off+L]; e=exp[:L]
    err=np.abs(c-e).max(axis=1)
    wrap=sr  # Index der Naht im Erwarteten
    around=slice(wrap-int(0.05*sr), wrap+int(0.05*sr))
    rms=lambda v: 20*np.log10(np.sqrt((v**2).mean())+1e-9)
    # 10-ms-Fenster RMS des Mitschnitts rund um die Naht (+-100 ms) und Mindestwert
    w=int(0.01*sr)
    segc=c[wrap-int(0.1*sr):wrap+int(0.1*sr),0]
    rm=[rms(segc[i:i+w]) for i in range(0,len(segc)-w+1,w)]
    res=dict(frames=int(len(cap)),start_off=int(off),verglichen_s=round(L/sr,2),
        max_abw_gesamt=float(err.max()), max_abw_um_naht=float(err[around].max()),
        rms_abw_dB=float(rms(c-e)), signal_dB=float(rms(e)),
        naht_min_rms10ms=round(min(rm),1), naht_max_rms10ms=round(max(rm),1),
        max_sample_schritt_naht=float(np.abs(np.diff(c[wrap-200:wrap+200,0])).max()),
        max_sample_schritt_sonst=float(np.abs(np.diff(c[wrap+2000:wrap+40000,0])).max()))
    out[s]=res
    res={k:(float(v) if not isinstance(v,(int,float)) else v) for k,v in res.items()}
    print(s,res)
json.dump(out,open('seam_ergebnis.json','w'),indent=1,default=float)
