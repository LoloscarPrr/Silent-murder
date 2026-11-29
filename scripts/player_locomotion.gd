extends RefCounted
## Pure movement policy + CharacterBody3D physics step. No HUD or animation dependency.
const WALK_SPEED := 3.75
const SPRINT_SPEED := 6.2
const CROUCH_SPEED := 1.85
const AIM_SPEED := 2.65
const ACCELERATION := 20.0
const DECELERATION := 26.0
const GRAVITY := 20.0

static func resolve_axis(touch_axis: Vector2, keyboard_axis: Vector2) -> Vector2:
 var axis := touch_axis if touch_axis.length() > .08 else keyboard_axis
 axis = axis.limit_length(1.0)
 if absf(axis.x) < .045:
  axis.x = 0.0
 if absf(axis.y) < .045:
  axis.y = 0.0
 return axis

static func is_running(sprint: bool, crouched: bool, aiming: bool) -> bool:
 return sprint and not crouched and not aiming

static func movement_speed(crouched: bool, aiming: bool, running: bool) -> float:
 if crouched:
  return CROUCH_SPEED
 if aiming:
  return AIM_SPEED
 if running:
  return SPRINT_SPEED
 return WALK_SPEED

static func next_horizontal(current: Vector2, basis: Basis, axis: Vector2, speed: float, delta: float) -> Vector2:
 var input_direction := Vector3(axis.x,0.0,axis.y)
 var direction := basis * input_direction
 var target := Vector2(direction.x,direction.z) * speed
 return current.move_toward(target,(ACCELERATION if axis.length() > .04 else DECELERATION)*delta)

static func step(body: CharacterBody3D, axis: Vector2, speed: float, delta: float) -> void:
 var current := Vector2(body.velocity.x,body.velocity.z)
 current = next_horizontal(current,body.global_transform.basis,axis,speed,delta)
 body.velocity.x = current.x
 body.velocity.z = current.y
 if not body.is_on_floor():
  body.velocity.y -= GRAVITY * delta
 else:
  body.velocity.y = -0.08
 body.move_and_slide()
