import SceneKit
import Metal
let a = CommandLine.arguments
let data = try! Data(contentsOf: URL(fileURLWithPath:a[1]))
let sc = SCNScene(); if ProcessInfo.processInfo.environment["LOCH"] != nil { sc.background.contents = NSColor.magenta }; var o = 0
func lin(_ v:Double)->Double { pow(v,2.2) }
var licht = ""
for z in try! String(contentsOfFile:a[1]+".lampen",encoding:.utf8).split(separator:"\n") { let v=z.split(separator:" ").map{Double($0)!}
 licht += "{ float3 d = float3(\(v[0]),\(v[1]),\(v[2]))-wp; float l=length(d); float q=l/\(v[6]); q=q*q; q=q*q; q=max(1.0-q,0.0); float3 e = float3(\(v[3]),\(v[4]),\(v[5]))*q*q*pow(l,-1.3)*max(dot(wn,d/l),0.0); float h=max(e.x,max(e.y,e.z)); if (h>0.8) { e *= (0.8+0.7*(1.0-exp((0.8-h)/0.7)))/h; } L += e; }\n" }
let um = (a.count>5 ? a[5] : "8a7fb4,0.5").split(separator:","); let uh = Int(um[0],radix:16)!; let uk = Double(um[1])!
let ul = [lin(Double(uh>>16)/255)*uk,lin(Double((uh>>8)&255)/255)*uk,lin(Double(uh&255)/255)*uk]
let frag = "float3 wp=(scn_frame.inverseViewTransform*float4(_surface.position,1.0)).xyz; float3 wn=normalize((scn_frame.inverseViewTransform*float4(_surface.normal,0.0)).xyz); float3 L=float3(\(ul[0]),\(ul[1]),\(ul[2]));\n"+licht+"float3 c=_surface.diffuse.rgb*L; float nb=clamp((length(_surface.position)-14.0)/81.0,0.0,1.0)*0.75; _output.color.rgb=mix(c,float3(0.07,0.05,0.09),nb);"
func u32()->Int { let v = data.subdata(in:o..<o+4).withUnsafeBytes{$0.load(as:UInt32.self)}; o+=4; return Int(v) }
while o < data.count {
  let n = u32(), art = u32()
  let p = data.subdata(in:o..<o+n*12); o+=n*12; let nn = data.subdata(in:o..<o+n*12); o+=n*12; let c = data.subdata(in:o..<o+n*16); o+=n*16
  func q(_ d:Data,_ s:SCNGeometrySource.Semantic,_ k:Int)->SCNGeometrySource { SCNGeometrySource(data:d,semantic:s,vectorCount:n,usesFloatComponents:true,componentsPerVector:k,bytesPerComponent:4,dataOffset:0,dataStride:k*4) }
  var idx = [UInt32](); idx.reserveCapacity(n); for i in stride(from:0,to:n,by:3) { idx += [UInt32(i),UInt32(i+2),UInt32(i+1)] }
  let g = SCNGeometry(sources:[q(p,.vertex,3),q(nn,.normal,3),q(c,.color,4)],elements:[SCNGeometryElement(indices:idx,primitiveType:.triangles)])
  let m = SCNMaterial(); m.lightingModel = .lambert; m.isDoubleSided = art==1; m.diffuse.contents = NSColor.white
  if art==2 { m.lightingModel = .constant } else { m.lightingModel = .lambert; m.shaderModifiers=[.fragment:frag] }
  g.materials=[m]; sc.rootNode.addChildNode(SCNNode(geometry:g)) }
let am = SCNNode(); am.light=SCNLight(); am.light!.type = .ambient; am.light!.intensity=1; am.light!.color=NSColor(red:0.66,green:0.70,blue:0.94,alpha:1); sc.rootNode.addChildNode(am)
let cam = SCNNode(); cam.camera=SCNCamera(); cam.camera!.fieldOfView=a.count>4 ? CGFloat(Double(a[4])!) : 62; cam.camera!.zNear=0.05; cam.camera!.zFar=300
let k = a[3].split(separator:",").map{CGFloat(Double($0)!)}
cam.position=SCNVector3(k[0],k[1],k[2]); cam.look(at:SCNVector3(k[3],k[4],k[5])); sc.rootNode.addChildNode(cam)
cam.camera!.screenSpaceAmbientOcclusionIntensity=0.28; cam.camera!.screenSpaceAmbientOcclusionRadius=0.7; cam.camera!.screenSpaceAmbientOcclusionBias=0.02
let re = SCNRenderer(device:MTLCreateSystemDefaultDevice(),options:nil); re.scene=sc; re.pointOfView=cam
let im = re.snapshot(atTime:0,with:CGSize(width:2560,height:1600),antialiasingMode:.multisampling4X)
let b = NSBitmapImageRep(data:im.tiffRepresentation!)!; try! b.representation(using:.jpeg,properties:[.compressionFactor:0.9])!.write(to:URL(fileURLWithPath:a[2]))
