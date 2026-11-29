extends CharacterBody3D
## Player facade: movement, camera, animation, combat and mission signals.
## Camera/locomotion implementation lives in independent modules (phase 03.1).

signal status_changed(status: String)
signal ammo_changed(magazine: int, reserve: int)
signal health_changed(current: int, maximum: int)
signal player_defeated() 
signal weapon_fired(origin: Vector3, radius: float)
signal melee_availability_changed(available: bool, label: String)

const VISUAL_SCRIPT = preload("res://scripts/cuervo_real_visual.gd")
const LEGACY_VISUAL_SCRIPT = preload("res://scripts/operative_visual.gd")
const WEAPON_SCRIPT = preload("res://scripts/weapon_controller.gd")
const MELEE_SCRIPT = preload("res://scripts/melee_controller.gd")
const LOCOMOTION = preload("res://scripts/player_locomotion.gd")
const CAMERA_RIG = preload("res://scripts/player_camera_rig.gd")
# Preserve existing controller constants during incremental migration.
const WALK_SPEED := LOCOMOTION.WALK_SPEED
const SPRINT_SPEED := LOCOMOTION.SPRINT_SPEED
const CROUCH_SPEED := LOCOMOTION.CROUCH_SPEED
const AIM_SPEED := LOCOMOTION.AIM_SPEED
const ACCELERATION := LOCOMOTION.ACCELERATION
const DECELERATION := LOCOMOTION.DECELERATION
const TURN_SMOOTH := CAMERA_RIG.TURN_SMOOTH
const TOUCH_SENSITIVITY := CAMERA_RIG.TOUCH_SENSITIVITY
const MOUSE_SENSITIVITY := CAMERA_RIG.MOUSE_SENSITIVITY
const MAX_HEALTH := 100
const STANDING_HEIGHT := 1.8
const CROUCHED_HEIGHT := 1.20

var health := MAX_HEALTH
var controls_locked := false
var _damage_grace := 0.0
var move_input := Vector2.ZERO
var is_sprinting := false
var is_crouching := false
var is_aiming := false

var _desired_yaw := 0.0
var _desired_pitch := -0.09
var _current_pitch := -0.09
var _camera_controller = CAMERA_RIG.new()
# Compatibility aliases for weapon controller and existing regression tests.
var _camera: Camera3D
var _rig: Node3D
var _collider: CollisionShape3D
var _capsule: CapsuleShape3D
var _visual: Node3D
var _weapon
var _melee

func _ready() -> void:
 name = "SilentKiller_Operative"
 _desired_yaw = rotation.y
 _make_collision()
 _visual = VISUAL_SCRIPT.new()
 add_child(_visual)
 # Preserve a usable game if the experimental GLB cannot import on a device.
 # Fallback is visible only if an actual character/animation dependency failed.
 if not _visual.call("is_ready_for_gameplay"):
  _visual.visible = false
  _visual.queue_free()
  _visual = LEGACY_VISUAL_SCRIPT.new()
  add_child(_visual)
 _make_camera()
 _weapon = WEAPON_SCRIPT.new()
 _weapon.operative = self
 _weapon.camera = _camera
 _weapon.visual = _visual
 _weapon.ammo_updated.connect(_on_ammo_updated)
 _weapon.gunshot_at.connect(_on_weapon_fired)
 _weapon.shot_report.connect(_on_shot_report)
 add_child(_weapon)
 _melee = MELEE_SCRIPT.new()
 _melee.player = self
 _melee.availability_changed.connect(_on_melee_available)
 _melee.attack_message.connect(_on_melee_message)
 _melee.attack_performed.connect(_on_melee_animation)
 add_child(_melee)
 status_changed.emit("OPERACIÓN NOCHE CERO • El Cuervo 3D Fase 11")
 health_changed.emit(health,MAX_HEALTH)

func _physics_process(delta: float) -> void:
 if controls_locked:
  velocity = Vector3.ZERO
  return
 _damage_grace = maxf(0.0,_damage_grace-delta)
 _current_pitch = _camera_controller.update_rotation(self,_desired_yaw,_current_pitch,_desired_pitch,delta)

 var keys := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
 var axis := LOCOMOTION.resolve_axis(move_input,keys)
 var running := LOCOMOTION.is_running(is_sprinting,is_crouching,is_aiming)
 var speed := LOCOMOTION.movement_speed(is_crouching,is_aiming,running)
 LOCOMOTION.step(self,axis,speed,delta)

 _update_crouch_shape(delta)
 var horizontal := Vector2(velocity.x,velocity.z).length()
 _visual.animate_pose(delta,minf(1.0,horizontal/maxf(speed,.1)),axis.x,is_crouching,is_aiming,running)
 _update_camera(delta)

func apply_look(delta_pixels: Vector2,touch: bool = true) -> void:
 var target := CAMERA_RIG.look_target(Vector2(_desired_yaw,_desired_pitch),delta_pixels,touch)
 _desired_yaw = target.x
 _desired_pitch = target.y

func toggle_crouch() -> void:
 if is_crouching:
  if not _can_stand():
   status_changed.emit("No hay espacio para levantarse")
   return
  is_crouching = false
  status_changed.emit("De pie")
 else:
  is_crouching = true
  is_sprinting = false
  status_changed.emit("Sigilo: agachado")

func toggle_aim() -> void:
 is_aiming = not is_aiming
 if is_aiming:
  is_sprinting = false
 status_changed.emit("Modo puntería" if is_aiming else "Explorando")

func set_fire_held(held: bool) -> void:
 if _weapon != null:
  _weapon.set_trigger_held(held)

func perform_melee() -> bool:
 if controls_locked or _melee == null:
  return false
 return _melee.try_attack()

func _on_melee_available(available: bool,label: String) -> void:
 melee_availability_changed.emit(available,label)

func _on_melee_message(message: String) -> void:
 status_changed.emit(message)

func _on_melee_animation(stealth: bool) -> void:
 if _visual != null:
  _visual.play_melee_animation(stealth)

func reload_weapon() -> void:
 if _weapon != null:
  _weapon.request_reload()

func get_ammo_label() -> String:
 return _weapon.get_ammo_label() if _weapon != null else "-- / --"

func receive_enemy_damage(amount: int) -> void:
 if controls_locked or health <= 0 or _damage_grace > 0.0 or amount <= 0:
  return
 health = maxi(0,health-amount)
 _damage_grace = .48
 health_changed.emit(health,MAX_HEALTH)
 if health == 0:
  _on_defeated()
 else:
  status_changed.emit("Bajo fuego: -%d HP" % amount)

func _on_defeated() -> void:
 # Keep health at zero until the retry button reloads the entire mission.
 # Emit only once even if two guards hit on the same physics frame.
 if controls_locked:
  return
 controls_locked = true
 velocity = Vector3.ZERO
 is_sprinting = false
 is_aiming = false
 move_input = Vector2.ZERO
 set_fire_held(false)
 status_changed.emit("Operativo neutralizado")
 player_defeated.emit()

func _on_weapon_fired(origin: Vector3,radius: float) -> void:
 weapon_fired.emit(origin,radius)

func _on_ammo_updated(magazine: int, reserve: int) -> void:
 ammo_changed.emit(magazine,reserve)

func _on_shot_report(message: String) -> void:
 status_changed.emit(message)

func _make_collision() -> void:
 _capsule = CapsuleShape3D.new()
 _capsule.radius = .32
 _capsule.height = STANDING_HEIGHT
 _collider = CollisionShape3D.new()
 _collider.name = "OperativeCollision"
 _collider.shape = _capsule
 _collider.position.y = STANDING_HEIGHT * .5
 add_child(_collider)

func _update_crouch_shape(delta: float) -> void:
 var wanted := CROUCHED_HEIGHT if is_crouching else STANDING_HEIGHT
 _capsule.height = move_toward(_capsule.height,wanted,delta * 2.5)
 _collider.position.y = _capsule.height*.5

func _can_stand() -> bool:
 var stand := CapsuleShape3D.new()
 stand.radius = _capsule.radius
 stand.height = STANDING_HEIGHT
 var query := PhysicsShapeQueryParameters3D.new()
 query.shape = stand
 query.transform = Transform3D(global_transform.basis,global_position+Vector3.UP*(STANDING_HEIGHT*.5))
 query.exclude = [get_rid()]
 query.collision_mask = collision_mask
 return get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func _make_camera() -> void:
 _camera_controller.setup(self,_desired_pitch)
 _rig = _camera_controller.rig
 _camera = _camera_controller.camera

func _update_camera(delta: float) -> void:
 var hide_visual: bool = _camera_controller.update(self,is_crouching,is_aiming,delta)
 if _visual != null and _visual.has_method("set_camera_near"):
  _visual.call("set_camera_near",hide_visual)
