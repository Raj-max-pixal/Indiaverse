import json,math,io,urllib.request,numpy as np
from PIL import Image
from concurrent.futures import ThreadPoolExecutor
Z=14
def ll(la,lo): n=2**Z*256; return (lo+180)/360*n,(1-math.asinh(math.tan(math.radians(la)))/math.pi)/2*n
def tile(a):
    for i in range(4):
        try: im=np.asarray(Image.open(io.BytesIO(urllib.request.urlopen(f"https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{Z}/{a[0]}/{a[1]}.png",timeout=30).read())).convert("RGB")).astype(float); return a,im[...,0]*256+im[...,1]+im[...,2]/256-32768
        except Exception as e: er=e
    raise er
for k,(la,lo,R) in json.load(open("places.json")).items():
    H=R*3.2; dla=H/110574; dlo=H/111320/math.cos(math.radians(la)); x0,y0=ll(la+dla,lo-dlo); x1,y1=ll(la-dla,lo+dlo)
    X=range(int(x0//256),int(x1//256)+1);Y=range(int(y0//256),int(y1//256)+1);A=np.zeros((len(Y)*256,len(X)*256))
    with ThreadPoolExecutor(12) as ex:
        for (x,y),im in ex.map(tile,[(x,y) for x in X for y in Y]): A[(y-Y[0])*256:(y-Y[0]+1)*256,(x-X[0])*256:(x-X[0]+1)*256]=im
    N=641; g=np.linspace(-H,H,N); o=np.zeros((N,N))
    px=[ll(la,lo+gx/111320/math.cos(math.radians(la)))[0]-X[0]*256-.5 for gx in g]; py=[ll(la-gz/110574,lo)[1]-Y[0]*256-.5 for gz in g]
    px=np.array(px);py=np.array(py);ix=np.floor(px).astype(int).clip(0,A.shape[1]-2);iy=np.floor(py).astype(int).clip(0,A.shape[0]-2);fx=(px-ix)[None];fy=(py-iy)[:,None]
    o=(A[iy][:,ix]*(1-fx)+A[iy][:,ix+1]*fx)*(1-fy)+(A[iy+1][:,ix]*(1-fx)+A[iy+1][:,ix+1]*fx)*fy
    np.save(f"raw/{k}_dem.npy",o.astype("f4")); c=o[240:401,240:401]; print(k,"far",o.min().round(),o.max().round(),"core",c.min().round(1),c.max().round(1),"mid",o[320,320].round(1))
