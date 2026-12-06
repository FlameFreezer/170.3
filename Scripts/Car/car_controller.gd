extends CharacterBody3D
signal update_values(String)

@export_category("Car Engine")
## Amount of acceleleration to apply from the throttle
@export var throttle_force: float
@export var max_engine_rpm: float
@export var engine_spindown_rate: float
@export_category("Wheels")
## Diameter of the wheels in meters
@export var wheel_diameter: float
@export var wheel_spindown_rate: float
## Max static friction force that can be applied
@export var static_friction_force: float
## Amount of kinetic friction force applied while car is slipping
@export var kinetic_friction_force: float
## List of gear ratios the car uses
@export var gear_ratios: Array[float]
@export var slipping_enabled: bool
@export_category("Steering")
## Time to turn the wheels from 0 degrees to the maximum value in seconds
@export var steer_time: float
## Highest angle the wheels can be turned to in degrees
@export var max_steering_angle: float
## Distance between front and back wheels - length of the chord the wheels make on the turning circle
@export var wheel_base: float
## Whether to have the car's steering angle return to zero if no steer input is provided
@export var steer_reset_enabled: bool

@export var reticle: Control

var _throttle_state: float = 0.0
var _wheel_rpm: float = 0.0
var _engine_rpm: float = 0.0
var _handbrake_state: float = 0.0
var _current_gear_ratio_index: int = 2
var _is_slipping: bool = false
## Current angle of the front tires in degrees
var _steer_angle: float = 0.0
var _steer_input: float = 0.0
var _time_since_throttle_press: float = 0.0
@onready var _left_front_wheel: MeshInstance3D = $"1703Ph2CarBody/1703PhTireFrontLeft"
@onready var _right_front_wheel: MeshInstance3D = $"1703Ph2CarBody/1703PhTireFrontRight"

func _ready() -> void:
	pass

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	
	read_input()
	
	turn_wheels(delta)
	
	simulate_engine(delta)
	
	accelerate_car()
	
	steer_car(delta)
	
	update_values.emit("Current gear: %d\nWheels sliding: %s\nGun locked on target: %s\nEnemies left: %d\n" % [get_current_gear(), utils.bool_to_string(_is_slipping), utils.bool_to_string(reticle._color == Color(1,1,0,1)), get_tree().get_node_count_in_group("enemy_cars")])
	#update_values.emit("Velocity: %v\nWheel RPM: %f\nGear Ratio Index: %d\nEngine RPM: %f\nSlipping: %s\nSteer Angle: %f" % [velocity, _wheel_rpm, _current_gear_ratio_index, _engine_rpm, utils.bool_to_string(_is_slipping), _steer_angle])
	
	move_and_slide()

func change_gear_ratio(shift: int) -> void:
	_current_gear_ratio_index = clampi(_current_gear_ratio_index + shift, 0, gear_ratios.size() - 1)

func get_gear_ratio() -> float:
	return gear_ratios[_current_gear_ratio_index]

func get_current_gear() -> int:
	if (_current_gear_ratio_index >= 2):
		return _current_gear_ratio_index - 1
	else:
		return _current_gear_ratio_index - 2

func get_forward() -> Vector3:
	return transform.basis * Vector3.FORWARD

func get_forward_velocity() -> Vector3:
	return velocity.project(get_forward())

func get_wheel_translation() -> float:
	return wheel_diameter * PI * _wheel_rpm / 60.0

func read_input() -> void:
	_throttle_state = float(Input.is_action_pressed("throttle")) - float(Input.is_action_pressed("engine brake"))
	
	if Input.is_action_pressed("handbrake"):
		_handbrake_state = 1.0
	else:
		_handbrake_state = 0.0
		
	if Input.is_action_just_pressed("upshift"):
		change_gear_ratio(1)
	if Input.is_action_just_pressed("downshift"):
		change_gear_ratio(-1)
	
	_steer_input = float(Input.is_action_pressed("steer left")) - float(Input.is_action_pressed("steer right"))

func simulate_engine(delta: float) -> void:
	# Spindown the engine if throttle is not in
	if _throttle_state <= 0.0:
		_engine_rpm = move_toward(_engine_rpm, 0.0, engine_spindown_rate * delta * (1 - 5 * _throttle_state))
		_time_since_throttle_press = 0.0
	# Apply throttle to the engine
	else:
		if _time_since_throttle_press == 0.0:
			_time_since_throttle_press = _engine_rpm * _engine_rpm / throttle_force / throttle_force
			if _time_since_throttle_press == 0.0:
				_time_since_throttle_press += delta
		else:
			_time_since_throttle_press += delta
		_engine_rpm = min(throttle_force * sqrt(_time_since_throttle_press), max_engine_rpm)
	# Set wheel rpm to ratio of engine rpm
	if _handbrake_state == 0.0:
		_wheel_rpm = _engine_rpm / get_gear_ratio()
	else:
		_wheel_rpm = 0.0
	# Spindown wheel rpm
	_wheel_rpm = move_toward(_wheel_rpm, 0.0, wheel_spindown_rate * delta)

func turn_wheels(delta: float) -> void:
	if _steer_input != 0.0:
		_steer_angle = move_toward(_steer_angle, max_steering_angle * _steer_input, delta / steer_time * max_steering_angle)
	# Make it easier to land the angle at 0 if steer reset is off
	elif !steer_reset_enabled and abs(_steer_angle) <= 5.0:
		_steer_angle = 0.0
	# If steer reset is on, move the steer angle towards zero if there is no input
	elif steer_reset_enabled:
		_steer_angle = move_toward(_steer_angle, 0.0, delta / steer_time * max_steering_angle)
	_left_front_wheel.rotation_degrees.y = _steer_angle
	_right_front_wheel.rotation_degrees.y = _steer_angle

func determine_slip_state(force_requested: Vector3) -> void:
	if slipping_enabled:
		if !_is_slipping and force_requested.length() > static_friction_force:
			_is_slipping = true
		elif _is_slipping and force_requested.length() < kinetic_friction_force:
			_is_slipping = false
	else:
		_is_slipping = false

func accelerate_car() -> void:
	var accel_impact: Vector3 = get_wheel_force()
	velocity += accel_impact
	
func get_wheel_force() -> Vector3:
	var forward_force: Vector3 = get_forward_force()
	var cornering_force: Vector3 = get_cornering_force()
	var force_request: Vector3 = forward_force + cornering_force
	determine_slip_state(force_request)
	if _is_slipping:
		force_request = velocity - get_wheel_translation() * get_forward()
		return -force_request.normalized() * kinetic_friction_force
	return get_forward_force() + get_cornering_force()

func get_forward_force() -> Vector3:
	return get_wheel_translation() * get_forward() - get_forward_velocity()

func get_cornering_force() -> Vector3:
	var horizontal: Vector3 = get_forward().rotated(Vector3.UP, deg_to_rad(-90))
	var slip_motion: Vector3 = velocity.project(horizontal)
	return -slip_motion

func steer_car(delta: float) -> void:
	if abs(_steer_angle) < 0.5:
		return
	var inner_angle: float = deg_to_rad(90.0 - abs(_steer_angle))
	var opposite_angle: float = PI - inner_angle - inner_angle
	var turn_radius: float = wheel_base * sin(inner_angle) / sin(opposite_angle)
	var angle_change: float = utils.get_vector2(velocity).length() * delta / turn_radius
	angle_change *= signf(_steer_angle) * signf(gear_ratios[_current_gear_ratio_index])
	rotation.y += angle_change
