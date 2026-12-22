"""Rebuild from game/ with Python 3, NumPy and SciPy. No third-party recordings."""
from pathlib import Path
import numpy as np
from scipy.signal import fftconvolve
import struct

R=24000
rng=np.random.default_rng(530)
bank={}
def begin(duration):
    global t
    t=np.arange(round(duration*R))/R

def band(lo,hi):
    f=np.fft.rfftfreq(len(t),1/R)
    a=np.fft.rfft(rng.standard_normal(len(t)))
    a*=np.minimum(1,f/max(1,lo))**3/np.sqrt(1+(f/hi)**6)
    a[0]=0
    s=np.fft.irfft(a,n=len(t))
    return s/s.std()

def decay(seconds,at=0,attack=.0007):
    age=np.maximum(t-at,0)
    return np.exp(-age/seconds)*(1-np.exp(-age/attack))

def tone(f):
    return np.sin(2*np.pi*t*f)

def save(key,s,loop=False):
    if not loop:
        # Early reflections followed by a diffuse outdoor tail.
        ir=band(150,2600)*decay(t[-1]*.145,.025)*.009
        ir[0]=1
        for delay,gain in [(.019,.19),(.043,-.13),(.086,.12),(.135,.07)]:
            ir[int(delay*R)]+=gain
        s=fftconvolve(s,ir)[:len(s)]
        s*=np.clip((t[-1]-t)*22,0,1)
    s=np.tanh(s*.8)
    bank[key]=(s/max(1e-6,abs(s).max())*28500).astype('<i2').tobytes()

# Sonic crack, expanding pressure pulse, muzzle wash, bolt return.
for k,f,span,tail in [('RIF',172,.048,.69),('SMG',227,.03,.4),('HVI',118,.067,.86),
                       ('SNP',109,.083,1.36),('MG',142,.047,.55),('MINI',210,.026,.32),
                       ('IFV',93,.082,.87),('LT',64,.13,1.25),('HT',51,.17,1.6),
                       ('ART',42,.23,2.1),('MTR',82,.1,1.03),('PULSE',196,.046,.66),
                       ('GAUSS',114,.072,.97),('RAIL',59,.14,1.72)]:
    begin(tail)
    s=band(2100,8000)*decay(.009)*(.12 if k=='MTR' else .79)
    s+=band(f*1.7,f*8)*decay(span)*.8+band(f*.75,f*2.3)*decay(span*1.85)*.51
    s+=tone(f*(1+.82*np.exp(-t*19)))*decay(span*.88)*.96
    if k in ['PULSE','GAUSS','RAIL']:
        s+=tone((1190 if k=='PULSE' else 725)*np.exp(-t*2.1))*decay(.12)*.54
    if k=='MTR':s+=tone(290-85*t)*decay(.16)*.38
    for a in [.051,.078]:
        s+=band(1400,5800)*decay(.006,a)*.34
    save(k,s)
for k,span in [('AT',.23),('RKT',.36),('SAM',.44)]:
    begin(1.45)
    s=band(110,420)*decay(.088)*.94+band(900,4800)*decay(.025)
    s+=band(250,2250)*decay(span,.04,.041)*.91+tone(340+97*t)*decay(span,.058,.08)*.18
    save(k,s)
for k,d in [('frag',.145),('impact',.29),('wreck',.38),('collapse',.52)]:
    begin(d*4+1)
    s=band(1200,8500)*decay(.015)*.74+band(90,520)*decay(d*.65)*.81
    s+=band(32,115)*decay(d,.005,.009)*1.2+tone(72*np.exp(-t*1.8))*decay(d)*.79
    gravel=band(440,4700)
    for at in sorted(rng.uniform(.045,d*3,32)):
        s+=gravel*decay(.014,at)*rng.uniform(.11,.45)*np.exp(-at/(2*d))
    if k in ['collapse','wreck']:
        for at in [.23,.34,.49,.69]:
            s+=band(58,260)*decay(.13,at)*(.54 if k=='collapse' else .25)
    save(k,s)
begin(.86)
save('shield',tone(510*np.exp(-t*2.2))*decay(.12)+band(200,2100)*decay(.064))
# Periodic, decorrelated noise layers and phase-locked harmonics for seamless loops.
begin(4)
def pulse(f,phase=0,power=8):
    return (.5+.5*np.sin(2*np.pi*f*t+phase))**power
for k,rate in [('boots',2.75),('gear',2.25)]:
    s=t*0
    for i in range(int(rate*4)):
        at=i/rate+rng.uniform(.005,.045)
        for offset,gain in [(0,1),(.079,.36),(.16,.21)]:
            a=(at+offset)%4
            age=(t-a)%4
            s+=gain*(band(63,194)*.96+band(400,2850)*.56)*np.exp(-age/.042)*np.minimum(age*620,1)
            s+=gain*band(2400,6200)*np.exp(-age/.088)*np.minimum(age*130,1)*(.24 if k=='gear' else .11)
    save(k,s,True)
for k,f,clack in [('track',36,8.5),('heavy',28,6.5),('diesel',46,10.5),('truck',51,0)]:
    rumble=band(45,290)*.22
    for j in range(1,8):
        rumble+=np.sin(2*np.pi*f*j*t+.35*tone(1.25)+j*.35)*(.34/j**.64)
    s=rumble*(.7+.5*pulse(f*.5,0,3))+band(180,1000)*.09
    if clack:
        s+=pulse(clack)*(band(390,3100)*.43+tone(850)*.12)+pulse(clack,1.15)*band(320,1200)*.26
    else:s+=band(320,2500)*.16
    save(k,s,True)
for k,blade in [('attack',21),('lift',15)]:
    chop=pulse(blade,0,5)+.44*pulse(blade,-1.6,7)
    s=(band(45,220)*.68+band(170,1060)*.28)*(.21+chop)*(.86+.21*tone(blade/4))
    s+=(tone(blade*3)*.21+tone(blade*4)*.14)*(.46+chop)
    s+=tone(674+.25*blade)*.032+band(720,2150)*.05
    save(k,s,True)
with Path('field_audio.bin').open('wb') as out:
    for name,data in bank.items():
        out.write(struct.pack('<12sI',name.encode(),len(data)))
        out.write(data)
print(len(bank),'clips')
