import SceneKit
import Metal
let a = CommandLine.arguments
let data = try! Data(contentsOf: URL(fileURLWithPath:a[1]))
// Umgebung: SONNE=hoch,seite in Grad, SONNENTON, HIMMEL (oben, mitte, horizont) und DUNST als r,g,b, WEITE = halbe Breite des Schattens
func env(_ n:String,_ d:[Double])->[Double] { ProcessInfo.processInfo.environment[n].map{$0.split(separator:",").map{Double($0)!}} ?? d }
let st=env("SONNE",[-41.25,28.65]).map{$0*Double.pi/180}, stn=env("SONNENTON",[1,0.93,0.8]), hi=env("HIMMEL",[0.10,0.33,0.66,0.60,0.80,0.90,0.95,0.86,0.72]), du=env("DUNST",[0.74,0.85,0.92]), we=env("WEITE",[22])[0]
let sc = SCNScene(); var o = 0
func u32()->Int { let v = data.subdata(in:o..<o+4).withUnsafeBytes{$0.load(as:UInt32.self)}; o+=4; return Int(v) }
while o < data.count {
  let n = u32(), art = u32()
  let p = data.subdata(in:o..<o+n*12); o+=n*12; let nn = data.subdata(in:o..<o+n*12); o+=n*12; let c = data.subdata(in:o..<o+n*16); o+=n*16
  func q(_ d:Data,_ s:SCNGeometrySource.Semantic,_ k:Int)->SCNGeometrySource { SCNGeometrySource(data:d,semantic:s,vectorCount:n,usesFloatComponents:true,componentsPerVector:k,bytesPerComponent:4,dataOffset:0,dataStride:k*4) }
  var idx = [UInt32](); idx.reserveCapacity(n); for i in stride(from:0,to:n,by:3) { idx += [UInt32(i),UInt32(i+2),UInt32(i+1)] }
  let g = SCNGeometry(sources:[q(p,.vertex,3),q(nn,.normal,3),q(c,.color,4)],elements:[SCNGeometryElement(indices:idx,primitiveType:.triangles)])
  let m = SCNMaterial(); m.lightingModel = art==2 ? .constant : .lambert; m.isDoubleSided = art==1; m.diffuse.contents = NSColor.white
  g.materials=[m]; sc.rootNode.addChildNode(SCNNode(geometry:g)) }
let sun = SCNNode(); sun.light = SCNLight(); sun.light!.type = .directional; sun.light!.intensity=1050; sun.light!.color=NSColor(red:stn[0],green:stn[1],blue:stn[2],alpha:1); sun.light!.castsShadow=true; sun.light!.shadowMapSize=CGSize(width:4096,height:4096); sun.light!.orthographicScale=we; sun.light!.shadowColor=NSColor(white:0,alpha:1); sun.light!.shadowMode = .forward; sun.light!.shadowBias=4; sun.light!.zNear=1; sun.light!.zFar=120
sun.eulerAngles = SCNVector3(st[0],st[1],0); let r = sun.worldFront; sun.position=SCNVector3(-CGFloat(r.x)*40,-CGFloat(r.y)*40,(we>22 ? 0 : -8)-CGFloat(r.z)*40); sc.rootNode.addChildNode(sun)
let am = SCNNode(); am.light=SCNLight(); am.light!.type = .ambient; am.light!.intensity=550; am.light!.color=NSColor(red:0.66,green:0.70,blue:0.94,alpha:1); sc.rootNode.addChildNode(am)
let cam = SCNNode(); cam.camera=SCNCamera(); cam.camera!.fieldOfView=a.count>4 ? CGFloat(Double(a[4])!) : 62; cam.camera!.zNear=env("NAH",[0.05])[0]; cam.camera!.zFar=300
let k = a[3].split(separator:",").map{CGFloat(Double($0)!)}
cam.position=SCNVector3(k[0],k[1],k[2]); cam.look(at:SCNVector3(k[3],k[4],k[5])); sc.rootNode.addChildNode(cam)
func zf(_ x:Double,_ y:Double)->Double { let v=sin(x*12.9+y*78.2)*43758.5; return v-floor(v) }
func wf(_ x:Double,_ y:Double)->Double { let i=floor(x),j=floor(y); var f=x-i,g=y-j; f=f*f*(3-2*f); g=g*g*(3-2*g); return (zf(i,j)*(1-f)+zf(i+1,j)*f)*(1-g)+(zf(i,j+1)*(1-f)+zf(i+1,j+1)*f)*g }
func ss(_ a:Double,_ b:Double,_ x:Double)->Double { let t=min(max((x-a)/(b-a),0),1); return t*t*(3-2*t) }
func mi(_ a:[Double],_ b:[Double],_ t:Double)->[Double] { (0..<3).map{a[$0]*(1-t)+b[$0]*t} }
let bw=4096,bh=2048; var px=[UInt8](repeating:255,count:bw*bh*4)
for y in 0..<bh { for x in 0..<bw { let el=(0.5-(Double(y)+0.5)/Double(bh))*Double.pi, az=((Double(x)+0.5)/Double(bw)-0.5)*2*Double.pi; let e=sin(el), h=max(e,0)
 var c=mi([hi[3],hi[4],hi[5]],[hi[0],hi[1],hi[2]],ss(0,0.55,h)); c=mi([hi[6],hi[7],hi[8]],c,ss(-0.02,0.10,e))
 let u=az*3,v=h*13; let n=wf(u,v)*0.6+wf(u*2.3+5,v*2+5)*0.28+wf(u*6,v*4)*0.12; let band=ss(0.03,0.10,h)*ss(0.42,0.2,h); let w=ss(0.56,0.62,n*band+(band-1)*0.2)
 c=mi(c,mi([0.72,0.80,0.90],[1,0.97,0.92],ss(0.58,0.72,n)),w*0.9)
 for k in 0..<3 { px[(y*bw+x)*4+k]=UInt8(min(1,pow(c[k],1/2.2))*255) } } }
let ctx=CGContext(data:&px,width:bw,height:bh,bitsPerComponent:8,bytesPerRow:bw*4,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
sc.background.contents = ctx.makeImage()!
cam.camera!.screenSpaceAmbientOcclusionIntensity=0.28; cam.camera!.screenSpaceAmbientOcclusionRadius=0.7; cam.camera!.screenSpaceAmbientOcclusionBias=0.02
let sea = SCNNode(geometry:SCNPlane(width:600,height:600)); sea.eulerAngles.x = -CGFloat.pi/2; sea.position.y = -2.6; sea.geometry!.firstMaterial!.diffuse.contents=NSColor(red:0.2,green:0.62,blue:0.75,alpha:1); sea.geometry!.firstMaterial!.lightingModel = .constant; if env("MEER",[1])[0]>0 { sc.rootNode.addChildNode(sea) }
if let q = ProcessInfo.processInfo.environment["BUCHT"]?.split(separator:",").map({Double($0)!}) { // Farben wie in meer.gdshader
  let n=4096; var w=[UInt8](repeating:255,count:n*n*4)
  for j in 0..<n { for i in 0..<n { let x=(Double(i)/Double(n)-0.5)*600, z=(Double(j)/Double(n)-0.5)*600
    var c=mi([0.02,0.36,0.52],[0.17,0.68,0.63],ss(0.62,1.0,sqrt(x*x/q[0]/q[0]+z*z/q[1]/q[1])+0.06*wf(x*0.06,z*0.06)))
    c=mi(c,[0.01,0.13,0.43],ss(25,130,z+0.35*abs(x))); c=mi(c,[0.65,0.88,0.90],ss(0.91,0.95,wf(x*0.7,z*2.6))*0.45*ss(160,50,sqrt(x*x+z*z)))
    for k in 0..<3 { w[(j*n+i)*4+k]=UInt8(min(1,pow(c[k],1/2.2))*255) } } }
  let g=CGContext(data:&w,width:n,height:n,bitsPerComponent:8,bytesPerRow:n*4,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
  sea.geometry!.firstMaterial!.diffuse.contents=g.makeImage()! }
sc.fogColor=NSColor(red:du[0],green:du[1],blue:du[2],alpha:1); sc.fogStartDistance=CGFloat(Double(ProcessInfo.processInfo.environment["NEBEL"] ?? "") ?? 18); sc.fogEndDistance = CGFloat(Double(ProcessInfo.processInfo.environment["NEBELENDE"] ?? "") ?? 250)
let re = SCNRenderer(device:MTLCreateSystemDefaultDevice(),options:nil); re.scene=sc; re.pointOfView=cam
let im = re.snapshot(atTime:0,with:CGSize(width:env("GROSS",[2560,1600])[0],height:env("GROSS",[2560,1600])[1]),antialiasingMode:.multisampling4X)
let b = NSBitmapImageRep(data:im.tiffRepresentation!)!; try! b.representation(using:.jpeg,properties:[.compressionFactor:0.9])!.write(to:URL(fileURLWithPath:a[2]))
