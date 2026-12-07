extends RefCounted
## Touch ownership and joystick policy. No HUD nodes, layout or scene dependencies.
const JOYSTICK_RADIUS := 78.0
const DEAD_ZONE := .09

var roles: Dictionary = {}
var move_touch := -1
var look_touch := -1
var joystick_center := Vector2.ZERO
var joystick_knob := Vector2.ZERO

func claim(index: int, at: Vector2, action: String, size: Vector2) -> String:
 # Caller releases an existing index first, including any held action.
 if roles.has(index):
  return ""
 if action != "":
  roles[index] = action
 elif move_touch == -1 and at.x < size.x*.39 and at.y > size.y*.35:
  roles[index] = "move"
  move_touch = index
  joystick_center = at
  joystick_knob = at
 elif look_touch == -1 and at.x >= size.x*.39:
  roles[index] = "look"
  look_touch = index
 else:
  roles[index] = "idle"
 return roles[index]

func role_for(index: int) -> String:
 return roles.get(index,"")

func release(index: int) -> String:
 var action := role_for(index)
 if action == "":
  return ""
 roles.erase(index)
 if action == "move" and move_touch == index:
  move_touch = -1
 elif action == "look" and look_touch == index:
  look_touch = -1
 return action

func action_held(action: String) -> bool:
 for index in roles:
  if roles[index] == action:
   return true
 return false

func set_idle_origin(size: Vector2) -> void:
 if move_touch == -1:
  joystick_center = Vector2(size.x*.13,size.y*.76)
  joystick_knob = joystick_center

func move_axis(at: Vector2, scale_factor: float) -> Vector2:
 var radius := JOYSTICK_RADIUS * scale_factor
 var offset := (at-joystick_center).limit_length(radius)
 joystick_knob = joystick_center + offset
 var axis := offset / radius
 if axis.length() < DEAD_ZONE:
  axis = Vector2.ZERO
 return axis

func reset(size: Vector2) -> void:
 roles.clear()
 move_touch = -1
 look_touch = -1
 set_idle_origin(size)

## Translate held/toggle actions into the existing player/mission contract.
## Returns optional status text; the presentation layer decides how to draw it.
func dispatch_press(action: String, operative, mission_manager) -> String:
 match action:
  "sprint":
   operative.is_sprinting = true
  "fire":
   operative.set_fire_held(true)
  "reload":
   operative.reload_weapon()
  "interact":
   if mission_manager != null:
    mission_manager.interact()
  "melee":
   operative.perform_melee()
  "crouch":
   operative.toggle_crouch()
   operative.is_sprinting = action_held("sprint")
  "aim":
   operative.toggle_aim()
   operative.is_sprinting = action_held("sprint")
  "info":
   return "Dedo izquierdo: mover  |  derecho: mirar  |  otro: correr"
 return ""

func dispatch_release(action: String, operative) -> void:
 match action:
  "move":
   operative.move_input = Vector2.ZERO
  "sprint":
   operative.is_sprinting = action_held("sprint")
  "fire":
   operative.set_fire_held(action_held("fire"))

func clear_player(operative) -> void:
 if operative != null:
  operative.move_input = Vector2.ZERO
  operative.is_sprinting = false
  operative.set_fire_held(false)
