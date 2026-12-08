# Member 1 – Main FSM and Programme Control Design

## 1. FSM States

| Code | State | Active Outputs |
|---|---|---|
| `4'd0` | `IDLE` | `prog_sel_en = 1`, all actuators OFF |
| `4'd1` | `PROGRAM_SELECT` | `prog_sel_en = 1`, all actuators OFF |
| `4'd2` | `DOOR_CHECK` | Waits for `door_closed = 1`, all actuators OFF |
| `4'd3` | `FILL` | `water_inlet = 1`, `timer_en = 1` |
| `4'd4` | `WASH` | `motor_mode = 2'b01` (Wash), `timer_en = 1` |
| `4'd5` | `DRAIN_1` | `drain_pump = 1`, `timer_en = 1` |
| `4'd6` | `RINSE` | `water_inlet = 1`, `motor_mode = 2'b01`, `timer_en = 1` |
| `4'd7` | `DRAIN_2` | `drain_pump = 1`, `timer_en = 1` |
| `4'd8` | `SPIN` | `motor_mode = 2'b10` (Spin), `timer_en = 1` |
| `4'd9` | `COMPLETE` | `cycle_done = 1`, all actuators OFF |

*(When `paused = 1` during any timed stage, `timer_en`, `water_inlet`, `drain_pump`, and `motor_mode` are all forced to `0`.)*

## 2. State Diagram

```mermaid
stateDiagram-v2
    [*] --> IDLE
    IDLE --> PROGRAM_SELECT : prog_up / prog_down
    IDLE --> DOOR_CHECK : start_pause / prog_confirm
    PROGRAM_SELECT --> DOOR_CHECK : prog_confirm / start_pause
    DOOR_CHECK --> FILL : door_closed && !spin_only
    DOOR_CHECK --> SPIN : door_closed && spin_only
    FILL --> WASH : timer_done && water_level >= NORMAL
    WASH --> DRAIN_1 : timer_done
    DRAIN_1 --> RINSE : timer_done && water_level == EMPTY
    RINSE --> DRAIN_2 : timer_done
    DRAIN_2 --> SPIN : timer_done && water_level == EMPTY
    SPIN --> COMPLETE : timer_done
    COMPLETE --> IDLE : start_pause / prog_confirm
```

## 3. State Transition Table

| Current State | Condition | Next State |
|---|---|---|
| Any state | `rst = 1` | `IDLE` |
| `IDLE` | `prog_up = 1` or `prog_down = 1` | `PROGRAM_SELECT` |
| `IDLE` | `start_pause = 1` or `prog_confirm = 1` | `DOOR_CHECK` |
| `PROGRAM_SELECT` | `prog_confirm = 1` or `start_pause = 1` | `DOOR_CHECK` |
| `DOOR_CHECK` | `door_closed = 1` and `spin_only = 0` | `FILL` |
| `DOOR_CHECK` | `door_closed = 1` and `spin_only = 1` | `SPIN` |
| `FILL` | `!paused && !timer_load && timer_done && water_level >= NORMAL` | `WASH` |
| `WASH` | `!paused && !timer_load && timer_done` | `DRAIN_1` |
| `DRAIN_1` | `!paused && !timer_load && timer_done && water_level == EMPTY` | `RINSE` |
| `RINSE` | `!paused && !timer_load && timer_done` | `DRAIN_2` |
| `DRAIN_2` | `!paused && !timer_load && timer_done && water_level == EMPTY` | `SPIN` |
| `SPIN` | `!paused && !timer_load && timer_done` | `COMPLETE` |
| `COMPLETE` | `start_pause = 1` or `prog_confirm = 1` | `IDLE` |

## 4. Washing Programmes

Demonstration durations (in seconds):

| Code | Programme | Fill | Wash | Drain | Rinse | Spin | Sequence |
|---|---|---|---|---|---|---|---|
| `2'd0` (`P1`) | Quick Wash | 6 s | 15 s | 6 s | 10 s | 10 s | Full cycle (short) |
| `2'd1` (`P2`) | Normal Wash | 10 s | 30 s | 10 s | 20 s | 20 s | Full cycle (standard) |
| `2'd2` (`P3`) | Heavy Wash | 12 s | 45 s | 12 s | 25 s | 25 s | Full cycle (extended) |
| `2'd3` (`P4`) | Spin Only | 0 s | 0 s | 0 s | 0 s | 20 s | `DOOR_CHECK -> SPIN -> COMPLETE` |

## 5. Module Hierarchy and Team Interface

`cycle_controller.v` wraps `programme_controller.v` and `washing_fsm.v` into a single block for Phase 1 integration.

| Signal | Direction | Width | Connected To | Description |
|---|---|---|---|---|
| `clk` | Input | 1 | Board clock | System clock |
| `rst` | Input | 1 | Member 4 (`BTNL`) | Active-high reset |
| `start_pause` | Input | 1 | Member 4 (`BTNC`) | 1-cycle debounced Start/Pause pulse |
| `prog_up` | Input | 1 | Member 4 (`BTNU`) | 1-cycle debounced Programme Up pulse |
| `prog_down` | Input | 1 | Member 4 (`BTND`) | 1-cycle debounced Programme Down pulse |
| `prog_confirm` | Input | 1 | Member 4 (`BTNR`) | 1-cycle debounced Confirm pulse |
| `door_closed` | Input | 1 | Member 3 | `1` = closed, `0` = open |
| `water_level` | Input | 2 | Member 3 | `00`=EMPTY, `01`=LOW, `10`=NORMAL, `11`=HIGH |
| `timer_done` | Input | 1 | Member 2 | `1` when current stage countdown reaches 0 |
| `timer_load` | Output | 1 | Member 2 | 1-cycle pulse to load `stage_time` into timer |
| `timer_en` | Output | 1 | Member 2 | `1` while timer should count down (`0` when paused) |
| `stage_time` | Output | 8 | Member 2 | Duration in seconds for the current stage |
| `water_inlet` | Output | 1 | Member 2 | `1` = water inlet ON |
| `drain_pump` | Output | 1 | Member 2 | `1` = drain pump ON |
| `motor_mode` | Output | 2 | Member 2 | `00`=OFF, `01`=WASH (CW/CCW), `10`=SPIN |
| `state` | Output | 4 | Member 4 | Current FSM state (`0`–`9`) |
| `prog_sel` | Output | 2 | Member 4 | Selected programme (`0`–`3` for P1–P4) |
| `paused` | Output | 1 | Member 4 | `1` when cycle is paused |
| `cycle_done` | Output | 1 | Member 4 | `1` when in `COMPLETE` state |
