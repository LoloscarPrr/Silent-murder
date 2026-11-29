extends Node3D
const PLAYER = preload("res://scripts/player_controller.gd")
var operative

func _ready() -> void:
 operative = PLAYER.new()
 add_child(operative)
 operative.set_physics_process(false)
 call_deferred("_run")

func _run() -> void:
 await get_tree().physics_frame
 var camera: Camera3D = operative._camera
 var rig: Node3D = operative._rig
 assert(camera == operative._camera_controller.camera and camera.get_parent() == rig,"Camera ownership changed")
 assert(operative._weapon.camera == camera,"Weapon lost camera reference")
 for i in range(60):
  operative._update_camera(1.0/60.0)
 assert(camera.position.length() > 3.0 and absf(camera.fov-66.0) < .1,"Unblocked camera incorrect")
 # Place a wall squarely on the real pivot-to-camera ray, clear of the body.
 var wall := StaticBody3D.new()
 var shape := BoxShape3D.new()
 shape.size = Vector3(.8,.8,.20)
 var collider := CollisionShape3D.new()
 collider.shape = shape
 wall.add_child(collider)
 add_child(wall)
 wall.global_position = rig.to_global(Vector3(.13,.02,.65))
 await get_tree().physics_frame
 await get_tree().physics_frame
 for i in range(60):
  operative._update_camera(1.0/60.0)
 assert(camera.position.length() < .9,"Camera did not retract against wall")
 assert(operative._visual.get_visual_status()["camera_fade_hidden"],"Near camera did not hide character")
 wall.queue_free()
 await get_tree().process_frame
 await get_tree().physics_frame
 await get_tree().physics_frame
 for i in range(60):
  operative._update_camera(1.0/60.0)
 assert(camera.position.length() > 3.0,"Camera did not return after obstacle removed")
 assert(not operative._visual.get_visual_status()["camera_fade_hidden"],"Character remained hidden")
 operative.is_aiming = true
 operative.is_crouching = true
 for i in range(60):
  operative._update_camera(1.0/60.0)
 assert(absf(camera.fov-51.0) < .1,"Aim zoom changed")
 assert(absf(rig.position.y-1.04) < .01,"Crouch pivot changed")
 assert(absf(camera.position.z-2.15) < .01,"Aim distance changed")
 print("PLAYER_CAMERA_TEST_PASS")
 get_tree().quit(0)
