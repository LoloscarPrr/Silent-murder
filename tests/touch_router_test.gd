extends Node3D
const ROUTER = preload("res://scripts/mobile_touch_router.gd")

class FakePlayer:
 var move_input := Vector2.ZERO
 var is_sprinting := false
 var aiming := false
 var fire := false
 var reload_count := 0
 func set_fire_held(value: bool) -> void:
  fire = value
 func toggle_aim() -> void:
  aiming = not aiming
  is_sprinting = false
 func reload_weapon() -> void:
  reload_count += 1

func _ready() -> void:
 var input := ROUTER.new()
 var player := FakePlayer.new()
 var size := Vector2(1280,720)
 var move := Vector2(150,550)
 var look := Vector2(800,300)
 input.reset(size)
 assert(input.joystick_center.is_equal_approx(Vector2(166.4,547.2)),"Idle joystick layout changed")
 assert(input.claim(11,move,"",size) == "move","Move assignment failed")
 assert(input.claim(11,look,"fire",size) == "","Duplicate finger overwrote ownership")
 assert(input.claim(22,look,"",size) == "look","Look assignment failed")
 assert(input.claim(23,look,"",size) == "idle","Extra touch stole look")
 assert(input.claim(24,move,"",size) == "idle","Extra touch stole joystick")
 assert(input.claim(25,move,"fire",size) == "fire","Button should win over movement zone")
 input.dispatch_press("fire",player,null)
 assert(player.fire,"Fire command missing")
 assert(input.claim(26,look,"fire",size) == "fire","Second fire owner missing")
 input.dispatch_release(input.release(25),player)
 assert(player.fire,"First release cleared second fire owner")
 input.dispatch_release(input.release(26),player)
 assert(not player.fire,"Last fire release stuck")
 assert(input.role_for(99) == "" and input.release(99) == "","Unknown touch changed state")
 var axis := input.move_axis(move+Vector2(1000,0),1.0)
 assert(axis.is_equal_approx(Vector2.RIGHT),"Joystick not clamped")
 assert(input.joystick_knob.is_equal_approx(move+Vector2(78,0)),"Joystick knob exceeded radius")
 assert(input.move_axis(move+Vector2(2,0),1.0) == Vector2.ZERO,"Joystick dead zone changed")
 input.set_idle_origin(Vector2(1920,1080))
 assert(input.joystick_center == move,"Resize moved active joystick")
 player.move_input = Vector2.RIGHT
 input.dispatch_release(input.release(11),player)
 assert(player.move_input == Vector2.ZERO and input.move_touch == -1,"Movement release failed")
 input.set_idle_origin(Vector2(1920,1080))
 assert(input.joystick_center.is_equal_approx(Vector2(249.6,820.8)),"Idle resize anchor incorrect")
 assert(input.look_touch == 22,"Movement release lost look")
 assert(input.claim(31,look,"sprint",size) == "sprint")
 input.dispatch_press("sprint",player,null)
 assert(input.claim(32,look,"aim",size) == "aim")
 input.dispatch_press("aim",player,null)
 assert(player.aiming and player.is_sprinting,"Aim lost held sprint")
 assert(input.claim(33,look,"reload",size) == "reload")
 input.dispatch_press("reload",player,null)
 input.dispatch_release(input.release(33),player)
 assert(player.reload_count == 1,"Reload should fire only on press")
 input.reset(size)
 input.clear_player(player)
 assert(input.roles.is_empty() and input.look_touch == -1 and input.move_touch == -1,"Reset leaked ownership")
 assert(not player.fire and not player.is_sprinting and player.move_input == Vector2.ZERO,"Reset left active commands")
 print("TOUCH_ROUTER_TEST_PASS")
 get_tree().quit(0)
