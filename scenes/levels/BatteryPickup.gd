extends Area2D
## BatteryPickup — restores flashlight battery on touch, then removes itself.
## A scarce resource placed by hand (never random) per docs/05_GAMEPLAY_SYSTEMS.md §6.

@export var amount_override: float = -1.0  # <0 = use config's per-pickup value


func _ready() -> void:
	# Detect the player (layer 2); pickups sit on the interactable layer (4).
	collision_layer = 1 << 3
	collision_mask = 1 << 1
	monitoring = true
	body_entered.connect(_on_body_entered)
	AssetLibrary.skin(self, "prop_battery")


func _on_body_entered(body: Node) -> void:
	if body is Player:
		var light: Flashlight = (body as Player).get_flashlight()
		if light:
			var amount := amount_override if amount_override >= 0.0 else light.config.battery_per_pickup
			light.add_battery(amount)
			print("[Pickup] Battery +%d" % int(amount))
		queue_free()
