"""The "Map of beaches" in Find a beach: land outlines and place names, written to beaches/map.js and beaches/map-na.js.

Drawn by the app itself, so no map service is used and nothing about the person is sent anywhere.
Land: OpenStreetMap simplified land polygons (ODbL, credited on the map and in Data & safety)
      https://osmdata.openstreetmap.de/download/simplified-land-polygons-complete-3857.zip
Towns: Natural Earth populated places (public domain) ne_10m_populated_places_simple.geojson, plus EXTRA below.
The beaches themselves come from beaches/list.js when the app runs, so a new beach needs no rebuild.
    pip install shapely pyshp;  python3 build.py <unzipped land folder> <places.geojson>
"""
import shapefile,json,math,sys,os
from shapely.geometry import shape,box
from shapely.ops import unary_union
R=20037508.342789244
def u(lon,lat): return (lon/180*R, math.log(math.tan(math.pi/4+lat*math.pi/360))*R/math.pi)
sf=shapefile.Reader(os.path.join(sys.argv[1],'simplified_land_polygons'))
BB=[s.bbox for s in sf.iterShapes()]
# world units: 0..1 web mercator, scaled by 2^20 integers (about 20m in the UK)
S=2**20
def q(x,y): return (round((x/R+1)/2*S), round((1-y/R)/2*S))
AB="0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_"
def enc(n):
    n=(n<<1)^(n>>31) if n>=0 else ((-n)<<1)-1
    s=''
    while n>31: s+=AB[(n&31)|32]; n>>=5
    return s+AB[n]
def poly(pts):
    out='';px=py=0
    for x,y in pts: out+=enc(x-px)+enc(y-py);px,py=x,y
    return out
def region(b,tol,minarea):
    """The land inside a box (west, south, east, north), simplified to tol map metres, without specks."""
    a=u(b[0],b[1]);c=u(b[2],b[3]);bx=box(a[0],a[1],c[0],c[1]);res=[]
    for i,bb in enumerate(BB):
        if bb[2]<a[0] or bb[0]>c[0] or bb[3]<a[1] or bb[1]>c[1] or (bb[2]-bb[0])*(bb[3]-bb[1])<minarea: continue
        g=shape(sf.shape(i).__geo_interface__)
        if not bx.contains(g): g=g.buffer(0).intersection(bx)
        g=g.simplify(tol)
        res+=[p for p in (getattr(g,"geoms",None) or [g]) if p.geom_type=="Polygon" and p.area>=minarea]
    return res
def pack(polys):
    """Joins pieces that overlap (so no line shows between them) and encodes each outline."""
    g=unary_union([p.buffer(0) for p in polys]);res=[]
    for p in getattr(g,"geoms",None) or [g]:
        pts=[]
        for x,y in p.exterior.coords:
            t=q(x,y)
            if not pts or t!=pts[-1]: pts.append(t)
        if len(pts)>3: res.append(poly(pts[:-1]))
    print(len(res),"outlines",sum(map(len,res)),"letters",file=sys.stderr);return res
# detail around Britain and Ireland; plainer outlines for the neighbours and North America
uk=region((-11.5,49.0,3.2,61.6),50,15000)
O=.03   # neighbouring pieces overlap a little, so they join up
far=lambda *b: region(b,15000,6e9)
eu=region((-14,36,3.2+O,49.0+O),900,4e6)+region((3.2,36,17,64),900,4e6)+region((-14,61.6-O,3.2+O,64),900,4e6)
# the rest of the world, plainly: seen only when the map is zoomed right out to take in a beach far away
rest=far(-51-O,-60,-14+O,83)+far(17-O,-60,180,83)+far(-14,64-O,17,83)+far(-14,-60,17,36+O)+far(-180,-60,-51,23+O)+far(-180,62-O,-51,83)
na0=far(-168-O,23,-51,62)   # North America: plain in map.js, in detail in map-na.js, whose "far" takes this one's place
na=region((-168,23,-51,62),1500,1.2e7)

EXTRA=[("Ullapool",57.895,-5.160,1500),("Stornoway",58.209,-6.387,7000),("Portree",57.413,-6.194,2300),("Kyle of Lochalsh",57.281,-5.714,700),
 ("John o\'Groats",58.638,-3.070,300),("Aviemore",57.195,-3.825,3000),("Truro",50.263,-5.051,21000),("Barnstaple",51.080,-4.058,24000),
 ("Haverfordwest",51.801,-4.969,12000),("Caernarfon",53.140,-4.270,9800),("Westport",53.800,-9.520,6000)]
RENAME={"Muineachan":"Monaghan","Ros Comain":"Roscommon","Kingston upon Hull":"Hull"}
def towns(b,minpop):
    r=[(RENAME.get(p["name"],p["name"]),g[1],g[0],int(p["pop_max"])) for p,g in ((f["properties"],f["geometry"]["coordinates"]) for f in json.load(open(sys.argv[2]))["features"])
       if b[0]<g[0]<b[2] and b[1]<g[1]<b[3] and (p["pop_max"]>=minpop or p["adm0name"] in ("United Kingdom","Ireland","Isle of Man","Jersey","Guernsey"))]
    return r
def out(name,land,far,t):
    t=sorted({x[0]:x for x in t}.values(),key=lambda x:-x[3])   # biggest first: it gets its name on the map first
    rows=[[n,*q(*u(lon,lat))] for n,lat,lon,_ in t]
    p=os.path.join(os.path.dirname(os.path.abspath(__file__)),"..","..","beaches",name+".js")
    v="TC_MAP_NA" if name=="map-na" else "TC_MAP"
    open(p,"w").write("// Land © OpenStreetMap contributors (ODbL); towns from Natural Earth. Built by locations/finder-map/build.py.\nwindow."+v+" = "+json.dumps(dict(land=land,far=far,towns=rows),ensure_ascii=False,separators=(",",":"))+";\n")
    print(name,len(rows),"towns",os.path.getsize(p),"bytes",file=sys.stderr)
out("map",pack(uk+eu),pack(rest+na0),towns((-11.5,40.2,6,61.6),900000)+EXTRA)
out("map-na",[],pack(rest+na),towns((-168,23,-51,62),600000))
