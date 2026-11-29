extends RefCounted
## Owns the camera nodes and camera-specific maths; caller owns body, input and visual.
const TURN_SMOOTH := 13.0
const TOUCH_SENSITIVITY := .0030
const MOUSE_SENSITIVITY := .0025

var rig: Node3D
var camera: Camera3D

func setup(body: CharacterBody3D, initial_pitch: float) -> void:
 rig = Node3D.new()
 rig.name = "ShoulderCameraPivot"
 rig.position = Vector3(0,1.47,0)
 body.add_child(rig)
 rig.rotation.x = initial_pitch
 camera = Camera3D.new()
 camera.name = "CollisionAwareCamera"
 camera.position = Vector3(.64,.08,3.00)
 camera.fov = 66.0
 camera.near = .06
 camera.current = true
 rig.add_child(camera)

static func look_target(previous: Vector2, delta_pixels: Vector2, touch: bool) -> Vector2:
 var sensitivity := TOUCH_SENSITIVITY if touch else MOUSE_SENSITIVITY
 return Vector2(previous.x - delta_pixels.x * sensitivity, clampf(previous.y - delta_pixels.y * sensitivity,-.88,.52))

func update_rotation(body: CharacterBody3D, yaw: float, pitch: float, target_pitch: float, delta: float) -> float:
 body.rotation.y = lerp_angle(body.rotation.y,yaw,minf(1.0,TURN_SMOOTH*delta))
 var current_pitch := lerpf(pitch,target_pitch,minf(1.0,10.0*delta))
 rig.rotation.x = current_pitch
 return current_pitch

## Return true when the visual adapter should hide the near-camera model.
## Caller remains responsible for the model and gun; ray/margins unchanged.
func update(body: CharacterBody3D, crouched: bool, aiming: bool, delta: float) -> bool:
 var pivot_height := (1.04 if crouched else 1.47)
 rig.position.y = lerpf(rig.position.y,pivot_height,minf(1.0,delta*7.0))
 var target_x := .46 if aiming else .66
 var target_distance := 2.15 if aiming else 3.08
 var desired_local := Vector3(target_x,.10,target_distance)
 var from := rig.global_position
 var to := rig.to_global(desired_local)
 var ray := PhysicsRayQueryParameters3D.create(from,to)
 ray.exclude = [body.get_rid()]
 ray.collision_mask = body.collision_mask
 var hit := body.get_world_3d().direct_space_state.intersect_ray(ray)
 var blocked := not hit.is_empty()
 if blocked:
  var allowed := maxf(.35,from.distance_to(hit["position"])-.20)
  desired_local = desired_local.normalized()*allowed
 var response := 16.0 if blocked else 7.5
 camera.position = camera.position.lerp(desired_local,minf(1.0,delta*response))
 camera.fov = lerpf(camera.fov,51.0 if aiming else 66.0,minf(1.0,delta*7.0))
 return blocked and camera.position.length() < 0.90
