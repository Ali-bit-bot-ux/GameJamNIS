# Asset Manifest — «Формулы на полях» (Margins of Physics)

All assets follow the 2.5D pop-up textbook standard: **zero untextured flat primitives**, deterministic procedural textures (`512x512` PNG), tuned PBR `StandardMaterial3D` properties, clean pivots, exact collision shapes, and `>= 0.03` offsets between layered meshes to eliminate z-fighting.

## 1. Physics Layers (`project.godot`)
| Bit | Layer # | Name | Value |
|---|---|---|---|
| 1 | Layer 1 | `World` | `1` |
| 2 | Layer 2 | `Hero` | `2` |
| 3 | Layer 3 | `DynamicProps` | `4` |
| 4 | Layer 4 | `Destructible` | `8` |
| 5 | Layer 5 | `Debris` | `16` |
| 6 | Layer 6 | `Triggers` | `32` |
| 7 | Layer 7 | `Magnets` | `64` |

All `RigidBody3D` entities enforce 2.5D simulation locks:
- `axis_lock_linear_z = true`
- `axis_lock_angular_x = true`
- `axis_lock_angular_y = true`

---

## 2. Procedural Textures & PBR Materials
Generated deterministically via `res://scripts/tools/generate_assets.gd`.

| Texture (`assets/textures/`) | Resolution | Material (`resources/materials/`) | Metallic | Roughness | Visual Description |
|---|---|---|---|---|---|
| `paper_grid.png` | `512x512` | `mat_paper_grid.tres` | `0.00` | `0.88` | Warm cream 5mm light-blue graph paper with fiber noise & vertical red margin line |
| `paper_lined.png` | `512x512` | `mat_paper_lined.tres` | `0.00` | `0.88` | Warm notebook ruled paper with subtle grain & edge shading |
| `wood_desk.png` | `512x512` | `mat_wood_desk.tres` | `0.00` | `0.65` | Warm oak wood grain with plank seams for desk & book trim |
| `wood_ruler.png` | `512x512` | `mat_wood_ruler.tres` | `0.00` | `0.55` | Wooden school ruler with crisp dark cm/mm tick marks |
| `brass_hero.png` | `512x512` | `mat_brass_hero.tres` | `0.86` | `0.26` | Brushed metallic warm brass with micro-patina |
| `eraser_rubber.png` | `512x512` | `mat_eraser_rubber.tres` | `0.00` | `0.85` | Two-tone coral-red / abrasive-blue speckled school rubber |
| `crate_wood.png` | `512x512` | `mat_crate_wood.tres` | `0.00` | `0.72` | Destructible crate planks with bevel border & fracture seams |
| `domino_ivory.png` | `512x512` | `mat_domino_ivory.tres` | `0.05` | `0.35` | Warm ivory domino face with center divider bar & dark pips |
| `copper_coil.png` | `512x512` | `mat_copper_coil.tres` | `0.88` | `0.30` | Wound metallic copper electromagnet wire ridges |
| `steel_metal.png` | `512x512` | `mat_steel_metal.tres` | `0.90` | `0.30` | Brushed steel plating with machined seams & rivets |
| `book_cover.png` | `512x512` | `mat_book_cover.tres` | `0.05` | `0.80` | Deep navy woven cloth hardcover with gold foil border |
| `flag_red.png` | `512x512` | `mat_flag_red.tres` | `0.00` | `0.78` | Woven crimson fabric pennant with stitched gold trim |
| `water_ink.png` | `512x512` | `mat_water_ink.tres` | `0.00` | `0.14` | Translucent watercolor turquoise fluid ripples (`transparency = 1`, `cull_mode = 2`, `albedo_color = Color(0.32, 0.72, 0.88, 0.48)`) |
| `mirror_glass.png` | `512x512` | `mat_mirror_glass.tres` | `0.92` | `0.08` | Silver-cyan brushed optical mirror with diagonal specular reflection streaks |
| `laser_ruby.png` | `512x512` | `mat_laser_ruby.tres` | `0.00` | `0.18` | Deep ruby crystal with crimson emission (`emission = Color(0.95, 0.14, 0.16, 1.0)`, `emission_energy_multiplier = 1.6`) |
| `pencil_yellow.png` | `512x512` | `mat_pencil_yellow.tres` | `0.05` | `0.45` | Warm yellow-ochre lacquered hexagonal pencil body with facet hatching & cedar wood seam |
| `wind_stream.png` | `512x512` | `mat_wind_stream.tres` | `0.00` | `0.25` | Translucent watercolor mint airflow ribbons (`transparency = 1`, `cull_mode = 2`, `albedo_color = Color(0.55, 0.88, 0.72, 0.34)`) |
| `chrono_brass.png` | `512x512` | `mat_chrono_brass.tres` | `0.82` | `0.32` | Aged brass chronometer dial with 12/60 tick scale & warm patina |
| `ghost_sketch.png` | `512x512` | `mat_ghost_sketch.tres` | `0.05` | `0.65` | Translucent blue-graphite tracing-paper sketch with fine hatching & dashed circles (`transparency = 1`, `albedo_color = Color(0.55, 0.78, 1.0, 0.72)`, rim + subtle emission) |

---

## 3. Composite 3D Prefabs (`scenes/prefabs/`)

### `book_spread.tscn`
- **Root:** `BookSpread` (`Node3D`)
- **Pivot:** Origin `(0, 0, 0)` sits on the top surface of the `MarginFloor` at book center.
- **Dimensions & Parts:**
  - `DeskSlab`: `48.0 x 0.6 x 18.0` at `(0, -1.68, -1.5)` (`mat_wood_desk.tres`)
  - `LeftCover` / `RightCover`: `19.6 x 0.18 x 13.0` at `(±10.2, -1.25, -1.5)` (`mat_book_cover.tres`)
  - `SpineStrip`: `1.0 x 0.16 x 13.1` at `(0, -1.29, -1.52)` (`mat_book_cover.tres`)
  - `LeftPageBlock` / `RightPageBlock`: `18.8 x 0.34 x 12.2` at `(±9.9, -0.95, -1.5)` (`mat_paper_lined.tres`)
  - `LeftPageBackdrop` / `RightPageBackdrop`: `18.5 x 14.0 x 0.08` at `(±9.35, 6.2, -1.24)` (`mat_paper_grid.tres`, front face at `z = -1.20`)
  - `PageGutterCrease`: `0.24 x 14.06 x 0.10` at `(0, 6.2, -1.19)` (`mat_paper_lined.tres`)
  - `BookmarkRibbon`: `0.32 x 15.0 x 0.04` at `(0.22, 5.5, -1.12)` (`mat_flag_red.tres`)
  - `MarginFloor` (`StaticBody3D`, layer `1`, mask `0`): `38.0 x 0.7 x 2.0` at `(0, -0.35, 0)`, top surface at `y = 0.0` (`mat_wood_desk.tres` + `BrassTrim` `mat_brass_hero.tres`)
  - `DeskPencil` (`Node3D`, non-colliding desk prop at `(-20.8, -1.21, -2.5)`): hexagonal `PencilBody` (`mat_pencil_yellow.tres`), `WoodCone` (`mat_wood_ruler.tres`), `GraphiteTip` (`mat_steel_metal.tres`), `BrassFerrule` (`mat_brass_hero.tres`), `PencilEraser` (`mat_eraser_rubber.tres`)
  - `DeskCompass` (`Node3D`, non-colliding desk prop at `(21.1, -1.24, -2.6)`): `CompassHinge`/`CompassHandle`/`LeftLeg`/`RightLeg` (`mat_brass_hero.tres`), `CrossBrace`/`LeftNeedle`/`RightNeedle` (`mat_steel_metal.tres`)

### `hero_ball.tscn`
- **Root:** `HeroBall` (`RigidBody3D`, `continuous_cd = true`, `contact_monitor = true`, `max_contacts_reported = 8`)
- **Layer / Mask:** `2` (`Hero`) / `45` (`1 | 4 | 8 | 32`)
- **Pivot:** Sphere center `(0, 0, 0)`
- **Dimensions & Parts:**
  - `CollisionShape3D`: `SphereShape3D(radius = 0.45)`
  - `CoreSphere`: `SphereMesh(r = 0.45)` (`mat_brass_hero.tres`)
  - `EquatorialGyroRing`: `TorusMesh(0.43..0.49)` (`mat_steel_metal.tres`)
  - `MeridianBand`: `TorusMesh(0.42..0.47)` rotated 90° Z (`mat_copper_coil.tres`)
  - `AccentRing`: `TorusMesh(0.46..0.51)` facing XY camera plane, emissive brushed brass material (`brass_hero.png`)

### `ruler_catapult.tscn`
- **Root:** `RulerCatapult` (`Node3D`)
- **Pivot:** Fulcrum base center `(0, 0, 0)`
- **Dimensions & Parts:**
  - `FulcrumBody` (`StaticBody3D`, layer `1`, mask `0`): `PrismMesh(0.75 x 0.65 x 0.90)` at `(0, 0.325, 0)` (`mat_wood_desk.tres`) + `BrassPin` at `(0, 0.65, 0)` (`mat_brass_hero.tres`) + `ConvexPolygonShape3D`
  - `RulerPlank` (`RigidBody3D`, layer `4`, mask `15`, `mass = 2.5`) at `(0, 0.78, 0)`: `BoxShape3D(4.2 x 0.18 x 0.85)`, `mat_wood_ruler.tres` + `BrassEndCapL`/`R` (`mat_brass_hero.tres`)
  - `PivotHinge` (`HingeJoint3D`) at `(0, 0.68, 0)` along Z axis (`±0.85 rad` limit)

### `bouncy_eraser.tscn`
- **Root:** `BouncyEraser` (`StaticBody3D`, layer `1`, mask `0`)
- **Pivot:** Base bottom center `(0, 0, 0)`
- **Dimensions & Parts:**
  - `WoodenBase` (`1.92 x 0.14 x 0.96`, `mat_wood_desk.tres`), 4 corner `Spring*` cylinders (`mat_brass_hero.tres`), `FerruleTrim` (`mat_steel_metal.tres`), `EraserPad` (`1.8 x 0.45 x 0.9`, `mat_eraser_rubber.tres`)
  - `CollisionShape3D`: `BoxShape3D(1.8 x 0.68 x 0.9)` at `(0, 0.34, 0)`
  - `BounceArea` (`Area3D`, layer `32`, mask `6`) at `(0, 0.72, 0)`: `BoxShape3D(1.76 x 0.16 x 0.88)`

### `destructible_block.tscn`
- **Root:** `DestructibleBlock` (`RigidBody3D`, layer `8`, mask `15`, `mass = 1.5`, `contact_monitor = true`, `max_contacts_reported = 6`)
- **Pivot:** Cube center `(0, 0, 0)`
- **Dimensions & Parts:**
  - `CollisionShape3D`: `BoxShape3D(1.0 x 1.0 x 1.0)`
  - `CrateCore`: `0.92 x 0.92 x 0.92` (`mat_crate_wood.tres`) + 12 recessed timber frame posts & rails (`0.10` thick, `mat_wood_desk.tres`)

### `domino_tile.tscn`
- **Root:** `DominoTile` (`RigidBody3D`, layer `4`, mask `15`, `mass = 1.2`)
- **Pivot:** Tile center `(0, 0, 0)`
- **Dimensions & Parts:**
  - `CollisionShape3D`: `BoxShape3D(0.24 x 1.80 x 0.75)`
  - `DominoBody` (`0.24 x 1.72 x 0.75`, `mat_domino_ivory.tres`), `TopCap`/`BottomCap` (`0.21 x 0.04 x 0.71`, `mat_domino_ivory.tres`), `DividerBand` (`0.26 x 0.05 x 0.77`, `mat_brass_hero.tres`)

### `magnet_coil.tscn`
- **Root:** `MagnetCoil` (`StaticBody3D`, layer `1`, mask `0`)
- **Pivot:** Base bottom center `(0, 0, 0)`
- **Dimensions & Parts:**
  - `BaseMount` (`1.5 x 0.20 x 1.0`, `mat_wood_desk.tres`), `IronYoke` (`1.2 x 0.24 x 0.60`, `mat_steel_metal.tres`), `CoilCylinder` (`r = 0.34, h = 0.85`, `mat_copper_coil.tres`)
  - `NorthPoleCap` (`mat_flag_red.tres`), `SouthPoleCap` (blue-tinted `steel_metal.png`)
  - `FieldRing`: translucent XY torus (`1.85..1.93`, `copper_coil.png`)
  - `CollisionShape3D`: `BoxShape3D(1.5 x 1.38 x 1.0)` at `(0, 0.69, 0)`
  - `FieldArea` (`Area3D`, layer `64`, mask `6`) at `(0, 0.85, 0)`: `SphereShape3D(radius = 3.5)`

### `pendulum.tscn`
- **Root:** `Pendulum` (`Node3D`)
- **Pivot:** Ceiling anchor center `(0, 0, 0)`
- **Dimensions & Parts:**
  - `CeilingAnchor` (`StaticBody3D`, layer `1`, mask `0`): `AnchorPlate` (`0.8 x 0.16 x 0.8`, `mat_brass_hero.tres`) + `PivotHub` (`mat_steel_metal.tres`)
  - `PendulumBob` (`RigidBody3D`, layer `4`, mask `15`, `mass = 4.0`) at `(0, -2.8, 0)`: `BobSphere` (`r = 0.52`, `mat_brass_hero.tres`), `BobBand` (`mat_steel_metal.tres`), `SteelRod` (`h = 2.66`, `mat_steel_metal.tres`), `SphereShape3D(r = 0.52)`
  - `PivotHinge` (`HingeJoint3D`) at `(0, -0.14, 0)` along Z axis

### `metal_beam.tscn`
- **Root:** `MetalBeam` (`RigidBody3D`, layer `4`, mask `15`, `mass = 3.5`)
- **Pivot:** Beam center `(0, 0, 0)`
- **Dimensions & Parts:**
  - `CollisionShape3D`: `BoxShape3D(3.2 x 0.35 x 0.8)`
  - `TopFlange` / `BottomFlange` (`3.2 x 0.08 x 0.8`, `mat_steel_metal.tres`), `WebCore` (`3.14 x 0.19 x 0.24`, `mat_steel_metal.tres`), 5 brass `Rivet*` studs (`mat_brass_hero.tres`)

### `steel_ball.tscn`
- **Root:** `SteelBall` (`RigidBody3D`, layer `4`, mask `15`, `mass = 2.0`)
- **Pivot:** Sphere center `(0, 0, 0)`
- **Dimensions & Parts:**
  - `CollisionShape3D`: `SphereShape3D(radius = 0.38)`
  - `SteelSphere` (`r = 0.38`, `mat_steel_metal.tres`), `MachinedGrooveBand` (`0.36..0.40`, `mat_copper_coil.tres`)

### `checkpoint_pin.tscn`
- **Root:** `CheckpointPin` (`Area3D`, layer `32`, mask `2`)
- **Pivot:** Pin base `(0, 0, 0)`
- **Dimensions & Parts:**
  - `WoodCollar` (`mat_wood_desk.tres`), `PinNeedle` (`mat_steel_metal.tres`), `BrassRing` (`mat_brass_hero.tres`), `PinHead` (`PrismMesh` tilted pennant, `mat_flag_red.tres`)
  - `CollisionShape3D`: `BoxShape3D(0.8 x 1.4 x 1.0)` at `(0, 0.7, 0)`

### `goal_flag.tscn`
- **Root:** `GoalFlag` (`Area3D`, layer `32`, mask `2`)
- **Pivot:** Pedestal base `(0, 0, 0)`
- **Dimensions & Parts:**
  - `WoodPedestal` (`mat_wood_desk.tres`), `FlagPole` (`mat_steel_metal.tres`), `BrassFinial` (`mat_brass_hero.tres`), `FlagBanner` (`PrismMesh` pennant, `mat_flag_red.tres`), `GlowRing` (emissive `brass_hero.png`)
  - `CollisionShape3D`: `BoxShape3D(1.4 x 2.4 x 1.2)` at `(0, 1.2, 0)`

### `hazard_strip.tscn`
- **Root:** `HazardStrip` (`Area3D`, layer `32`, mask `2`)
- **Pivot:** Floor strip base center `(0, 0, 0)`
- **Dimensions & Parts:**
  - `HazardBar` (`BoxMesh` `2.0 x 0.22 x 1.2` at `(0, 0.11, 0)`, `mat_flag_red.tres` with subtle pulsing red emission)
  - `RailFront` / `RailBack` (`BoxMesh` `2.06 x 0.24 x 0.10` at `(0, 0.12, ±0.68)`, `mat_wood_desk.tres`)
  - `CollisionShape3D`: `BoxShape3D(2.0 x 0.24 x 1.2)` at `(0, 0.12, 0)`

### `pressure_gate.tscn`
- **Root:** `PressureGate` (`Node3D`)
- **Pivot:** Scale base bottom center `(0, 0, 0)`
- **Dimensions & Parts:**
  - `ScaleBase` (`StaticBody3D`, layer `1`, mask `0`): `BaseMesh` (`1.8 x 0.16 x 1.1`, `mat_wood_desk.tres`) + `CollisionShape3D` at `(0, 0.02, 0)`
  - `ScalePlate` (`MeshInstance3D`): `1.5 x 0.10 x 0.96` (`mat_brass_hero.tres`) at `(0, 0.14, 0)` (depresses to `y = 0.09` under load)
  - `StatusLamp` (`MeshInstance3D`): `CylinderMesh(r = 0.08..0.09, h = 0.12)` at `(0.7, 0.24, 0.45)`, duplicated `mat_flag_red.tres` (red closed / green-gold open)
  - `PlateArea` (`Area3D`, layer `32`, mask `6`) at `(0, 0.45, 0)`: `BoxShape3D(1.5 x 0.7 x 1.1)`
  - `GateDoor` (`StaticBody3D`, layer `1`, mask `0`) at `gate_offset` (`(2.2, 1.7, 0)`): `DoorMesh` (`0.55 x 3.4 x 1.4`, `mat_crate_wood.tres`), `DoorTrimTop`/`DoorTrimBottom` (`mat_brass_hero.tres`), `CollisionShape3D` (`BoxShape3D` matching `gate_size`)

### `fluid_tank.tscn`
- **Root:** `FluidTank` (`Area3D`, layer `32`, mask `6`)
- **Pivot:** Tank center `(0, 0, 0)`
- **Dimensions & Parts:**
  - `WaterMesh` (`MeshInstance3D`): `BoxMesh(6.0 x 4.0 x 1.3)` at `(0, 0, 0)` (`mat_water_ink.tres`)
  - `TankFrame` (`Node3D` decorative non-colliding frame posts & bottom trim for free top/side entry):
    - `BottomTrim`: `6.12 x 0.12 x 1.38` at `(0, -2.06, 0)` (`mat_wood_desk.tres`)
    - `LeftPost` / `RightPost`: `0.12 x 4.12 x 0.16` at `(±3.06, 0, 0.68)` (`mat_brass_hero.tres`)
    - `BackRim`: `6.12 x 0.12 x 0.12` at `(0, 2.04, -0.68)` (`mat_brass_hero.tres`)
  - `CollisionShape3D`: `BoxShape3D(6.0 x 4.0 x 1.4)` at `(0, 0, 0)`

### `buoyant_raft.tscn`
- **Root:** `BuoyantRaft` (`RigidBody3D`, layer `4`, mask `15`, `mass = 2.2`, `axis_lock_linear_z/angular_x/angular_y = true`)
- **Pivot:** Raft center `(0, 0, 0)`
- **Dimensions & Parts:**
  - `CollisionShape3D`: `BoxShape3D(2.6 x 0.34 x 1.0)`
  - `PlankTop` / `PlankBot`: `2.6 x 0.10 x 0.96` at `(0, ±0.12, 0)` (`mat_wood_ruler.tres`)
  - `PlankMid`: `2.56 x 0.08 x 0.90` at `(0, 0, 0)` (`mat_wood_ruler.tres`, `0.03` vertical & Z recess)
  - `StrapL` / `StrapR`: `0.18 x 0.36 x 1.02` at `(±0.85, 0, 0)` (`mat_brass_hero.tres`)

### `laser_emitter.tscn`
- **Root:** `LaserEmitter` (`StaticBody3D`, layer `1`, mask `0`)
- **Pivot:** Base bottom center `(0, 0, 0)`
- **Dimensions & Parts:**
  - `BaseMount`: `1.0 x 0.20 x 0.9` at `(0, 0.10, 0)` (`mat_wood_desk.tres`)
  - `CradlePost`: `0.32 x 0.22 x 0.44` at `(-0.08, 0.25, 0)` (`mat_steel_metal.tres`)
  - `BrassBarrel`: `CylinderMesh(r = 0.16..0.18, h = 0.96)` rotated along X at `(0.04, 0.42, 0)` (`mat_brass_hero.tres`)
  - `CopperFins`: `CylinderMesh(r = 0.22, h = 0.36)` rotated along X at `(-0.12, 0.42, 0)` (`mat_copper_coil.tres`)
  - `RubyLens`: `CylinderMesh(r = 0.11..0.13, h = 0.18)` rotated along X at `(0.58, 0.42, 0)` (`mat_laser_ruby.tres`)
  - `BeamContainer` (`Node3D`) at `(0.62, 0.42, 0)`
  - `CollisionShape3D`: `BoxShape3D(1.1 x 0.8 x 0.9)` at `(0, 0.4, 0)`

### `optic_mirror.tscn`
- **Root:** `OpticMirror` (`StaticBody3D`, layer `1`, mask `0`)
- **Pivot:** Rotation hub center `(0, 0, 0)`
- **Dimensions & Parts:**
  - `MountBase`: `0.7 x 0.24 x 0.7` at `(0, -0.45, 0)` (`mat_wood_desk.tres`), `StandPost`: `CylinderMesh(r = 0.09..0.11, h = 0.30)` at `(0, -0.24, 0)` (`mat_steel_metal.tres`), `PivotHub`: `CylinderMesh(r = 0.14, h = 1.12)` along Z at `(0, 0, 0)` (`mat_brass_hero.tres`), `CollisionShape3D`: `BoxShape3D(0.5 x 0.24 x 0.6)` at `(0, -0.45, 0)`
  - `MirrorHead` (`Node3D` at `(0, 0, 0)`):
    - `MirrorGlass`: `1.8 x 0.14 x 1.0` at `(0, 0.04, 0)` (`mat_mirror_glass.tres`)
    - `MirrorBacking`: `1.84 x 0.10 x 1.04` at `(0, -0.09, 0)` (`mat_wood_desk.tres`)
    - `MirrorCollider` (`StaticBody3D`, layer `1`, mask `0`): `BoxShape3D(1.8 x 0.24 x 1.0)` at `(0, 0, 0)` (rotates with `MirrorHead`)

### `photo_sensor_gate.tscn`
- **Root:** `PhotoSensorGate` (`Node3D`)
- **Pivot:** Sensor base bottom center `(0, 0, 0)`
- **Dimensions & Parts:**
  - `SensorMount` (`StaticBody3D`, layer `1`, mask `0`) at `(0, 0.45, 0)`: `BoxMesh(0.95 x 0.9 x 0.95)` (`mat_wood_desk.tres`) + `CollisionShape3D`
  - `SensorLens` (`StaticBody3D`, layer `1`, mask `0`) at `(0, 1.05, 0)`: `BoxMesh(0.8 x 0.8 x 0.9)` (`mat_mirror_glass.tres`) + `BoxShape3D(0.8 x 0.8 x 1.0)`
  - `StatusLamp` (`MeshInstance3D`) at `(0, 1.60, 0.35)`: `CylinderMesh(r = 0.09..0.11, h = 0.30)` (`mat_flag_red.tres`)
  - `GateDoor` (`StaticBody3D`, layer `1`, mask `0`) at `(2.2, 1.7, 0)`: `DoorMesh` (`0.55 x 3.4 x 1.4`, `mat_crate_wood.tres`), `DoorTrimTop`/`DoorTrimBottom` (`0.61 x 0.14 x 1.46`, `mat_brass_hero.tres`), `CollisionShape3D` (`BoxShape3D(0.55 x 3.4 x 1.4)`)

### `thermal_vent.tscn`
- **Root:** `ThermalVent` (`Area3D`, layer `32`, mask `6`)
- **Pivot:** Airflow column center `(0, 0, 0)`
- **Dimensions & Parts:**
  - `StreamMesh` (`MeshInstance3D`): `BoxMesh(2.6 x 5.2 x 1.2)` at `(0, 0, 0)` (`mat_wind_stream.tres`)
  - `VentBase` (`Node3D` at `(0, -2.5, 0)`, decorative non-colliding wood/brass grate): `BaseFrame` (`2.74 x 0.16 x 1.34`, `mat_wood_desk.tres`), `RimFront`/`RimBack` (`2.78 x 0.14 x 0.08`, `mat_brass_hero.tres`), `LouverLeft`/`LouverCenter`/`LouverRight` (`0.26 x 0.08 x 1.24`, `mat_brass_hero.tres`)
  - `CollisionShape3D`: `BoxShape3D(2.6 x 5.2 x 1.4)` at `(0, 0, 0)`

### `timed_gate.tscn`
- **Root:** `TimedGate` (`Node3D`)
- **Pivot:** Base floor center `(0, 0, 0)`
- **Dimensions & Parts:**
  - `ClockHousing` (`StaticBody3D`, layer `1`, mask `0`) at `(0, 1.3, -0.45)`: `HousingMesh` (`1.08 x 1.08 x 0.24`, `mat_wood_desk.tres`), `ClockFace` (`CylinderMesh(r = 0.44, h = 0.08)` rotated along Z, `mat_chrono_brass.tres`), `CollisionShape3D` (`BoxShape3D(1.08 x 1.08 x 0.24)` at `(0, 0, -0.14)`)
  - `ClockHand` (`MeshInstance3D`) at `(0, 1.3, -0.25)`: `BoxMesh(0.08 x 0.36 x 0.05)` (`mat_flag_red.tres`)
  - `StatusLamp` (`MeshInstance3D`) at `(0, 2.05, 0.25)`: `CylinderMesh(r = 0.09..0.11, h = 0.26)` (`mat_flag_red.tres`)
  - `GateDoor` (`StaticBody3D`, layer `1`, mask `0`) at `(1.6, 1.7, 0)`: `DoorMesh` (`0.55 x 3.4 x 1.4`, `mat_crate_wood.tres`), `DoorTrimTop`/`DoorTrimBottom` (`0.61 x 0.14 x 1.46`, `mat_brass_hero.tres`), `CollisionShape3D` (`BoxShape3D(0.55 x 3.4 x 1.4)`)

### `ghost_ball.tscn`
- **Root:** `GhostBall` (`RigidBody3D`, `freeze = true`, `freeze_mode = 1` / `FREEZE_MODE_KINEMATIC`, `gravity_scale = 0.0`, `mass = 1.0`, `axis_lock_linear_z/angular_x/angular_y = true`)
- **Layer / Mask:** `4` (`DynamicProps`) / `13` (`1 | 4 | 8`, skips `Hero` layer `2` while interacting with world, props, destructibles, and `PressureGate/PlateArea`)
- **Pivot:** Sphere center `(0, 0, 0)`
- **Dimensions & Parts:**
  - `CollisionShape3D`: `SphereShape3D(radius = 0.45)`
  - `GhostSphereMesh`: `SphereMesh(r = 0.45, h = 0.9)` (`mat_ghost_sketch.tres`)
  - `SketchRingMesh`: `TorusMesh(0.48..0.54)` facing XY camera plane (`mat_ghost_sketch.tres`)
