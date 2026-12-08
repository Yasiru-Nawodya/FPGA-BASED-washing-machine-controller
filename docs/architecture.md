# System Architecture (Phase 1)

## Block Diagram

```text
                +-----------------------+
                |      User Input       |
                |       Member 4        |
                | (BTNC/U/D/L/R, Deb.)  |
                +-----------+-----------+
                            |
                            v
                +-----------------------+
                |       Main FSM        |
                |       Member 1        |
                |  (cycle_controller)   |
                +-----------+-----------+
                            |
          +-----------------+-----------------+
          |                 |                 |
          v                 v                 v
    +-----------+     +-----------+     +-----------+
    |   Timer   |     |   Motor   |     |Water/Pump |
    |  Member 2 |     |  Member 2 |     |  Member 2 |
    +-----------+     +-----------+     +-----------+
                            ^
                            |
                +-----------+-----------+
                |        Sensors        |
                |       Member 3        |
                | (Door, Water, Temp)   |
                +-----------+-----------+
                            |
                            v
                +-----------------------+
                |   Status & Display    |
                |       Member 4        |
                |    (7-Seg & LEDs)     |
                +-----------------------+
```

## Subsystems and Ownership

| Subsystem | Owner | Modules |
|---|---|---|
| Top-Level Wrapper | Shared Integration | `washing_machine_top.v` |
| Main FSM & Programmes | Member 1 (30%) | `programme_controller.v`, `washing_fsm.v`, `cycle_controller.v` |
| Timing & Actuators | Member 2 (30%) | `timer_controller.v`, `motor_controller.v`, `water_controller.v`, `pump_controller.v` |
| Sensors & Monitoring | Member 3 (25%) | `sensor_manager.v`, `door_sensor.v`, `water_level_sensor.v`, `temperature_sensor.v`, `motor_feedback.v` |
| User Interface & Display | Member 4 (15%) | `input_controller.v`, `debounce.v`, `sevenseg_controller.v`, `display_decoder.v`, `led_controller.v` |

## Board I/O Mapping (Nexys A7)

- **Buttons:** `BTNC` (Start/Pause), `BTNU` (Programme Up), `BTND` (Programme Down), `BTNL` (Reset), `BTNR` (Confirm)
- **Switches (Phase 1 sensor inputs):** `SW[0]` (door closed), `SW[2:1]` (water level), `SW[3]` (overtemperature), `SW[4]` (motor running)
- **LEDs:** `LED0` Machine ON, `LED1` Filling, `LED2` Washing, `LED3` Rinsing, `LED4` Draining, `LED5` Spinning, `LED6` Pause/Warning, `LED7` Complete
- **7-Segment Display:** Programme (`P1`–`P4`), remaining time, and stage code (connected by Member 4)
