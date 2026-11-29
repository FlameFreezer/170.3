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
@export var handbrake_power: float
## Max static friction force that can be applied
@export var static_friction_force: float
@export var kinetic_friction_force: float
@export var gear_ratios: Array[float]
@export var max_wheel_rpm: float
@export var slipping_enabled: bool
@export_category("Steering")
## Time to turn the wheels from 0 degrees to the maximum value in seconds
@export var steer_time: float
## Highest angle the wheels can be turned to in degrees
@export var max_steering_angle: float
## Time it takes to rotate the car by the current wheel angle in seconds
@export var car_steer_time: float
@export var steer_reset_enabled: bool

var _throttle_state: float = 0.0
var _wheel_rpm: float = 0.0
var _engine_rpm: float = 0.0
var _handbrake_state: float = 0.0
var _current_gear_ratio_index: int = 2
var _is_slipping: bool = false
var _steer_angle: float = 0.0
var _steer_input: float = 0.0

func _ready() -> void:
	pass

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	
	read_input()
	
	turn_wheels(delta)
	
	simulate_engine(delta)
	
	determine_slip_state()
	
	accelerate_car()
	
	steer_car(delta)
	
	update_values.emit("Velocity: %v\nWheel RPM: %f\nGear Ratio Index: %d\nEngine RPM: %f\nSlipping: %s\nSteer Angle: %f" % [velocity, _wheel_rpm, _current_gear_ratio_index, _engine_rpm, utils.bool_to_string(_is_slipping), _steer_angle])
	
	move_and_slide()

func change_gear_ratio(shift: int) -> void:
	_current_gear_ratio_index = clampi(_current_gear_ratio_index + shift, 0, gear_ratios.size() - 1)

func get_gear_ratio() -> float:
	return gear_ratios[_current_gear_ratio_index]

func get_forward() -> Vector3:
	return transform.basis * Vector3.FORWARD

func get_forward_velocity() -> Vector3:
	return get_forward() * velocity.dot(get_forward())

func get_wheel_translation() -> float:
	return wheel_diameter * PI * _wheel_rpm / 60.0

func read_input() -> void:
	if Input.is_action_pressed("throttle"):
		_throttle_state = 1.0
	else:
		_throttle_state = 0.0
	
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
	# Apply throttle to the engine
	_engine_rpm = move_toward(_engine_rpm, max_engine_rpm, _throttle_state * throttle_force * delta)
	# Spindown the engine if throttle is not in
	if _throttle_state == 0.0:
		_engine_rpm = move_toward(_engine_rpm, 0.0, (engine_spindown_rate + _handbrake_state * handbrake_power * abs(get_gear_ratio())) * delta)
	# Set wheel rpm to ratio of engine rpm
	if _handbrake_state == 0.0:
		_wheel_rpm = _engine_rpm / get_gear_ratio()
	# Spindown wheel rpm
	_wheel_rpm = move_toward(_wheel_rpm, 0.0, (wheel_spindown_rate + _handbrake_state * handbrake_power) * delta)

func turn_wheels(delta: float) -> void:
	if _steer_input != 0.0:
		_steer_angle = move_toward(_steer_angle, max_steering_angle * _steer_input, delta / steer_time * max_steering_angle)
	# Make it easier to land the angle at 0 if steer reset is off
	elif !steer_reset_enabled and abs(_steer_angle) <= 5.0:
		_steer_angle = 0.0
	# If steer reset is on, move the steer angle towards zero if there is no input
	elif steer_reset_enabled:
		_steer_angle = move_toward(_steer_angle, 0.0, delta / steer_time * max_steering_angle * 2.0)

func determine_slip_state() -> void:
	if slipping_enabled:
		if !_is_slipping and abs(_wheel_rpm) > max_wheel_rpm:
			_is_slipping = true
		elif _is_slipping and abs(_wheel_rpm) < kinetic_friction_force:
			_is_slipping = false
	else:
		_is_slipping = false

func accelerate_car() -> void:
	var accel_impact: Vector3 = get_forward_force() + get_cornering_force()
	velocity += accel_impact

func get_forward_force() -> Vector3:
	if !_is_slipping:
		return get_wheel_translation() * get_forward() - get_forward_velocity()
	else:
		return -kinetic_friction_force * velocity.normalized()

func get_cornering_force() -> Vector3:
	var horizontal: Vector3 = get_forward().rotated(Vector3.UP, deg_to_rad(-90))
	var slip_motion: Vector3 = velocity.project(horizontal)
	if !_is_slipping:
		return -slip_motion
	else:
		# TODO: return kinetic friction force projected in direction of slip_motion
		return Vector3.ZERO
	
func steer_car(delta: float) -> void:
	if velocity.length_squared() > 0.0:
		rotation_degrees.y += _steer_angle * delta * car_steer_time
