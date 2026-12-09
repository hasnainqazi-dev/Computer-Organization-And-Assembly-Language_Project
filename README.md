<div align="center">

# 💧 Water Tank Level Controller — 8086 Assembly

**An automatic water tank controller written in 8086 assembly, run on emu8086, with an interactive web dashboard that runs the same code one instruction at a time.**

![Assembly](https://img.shields.io/badge/Language-8086%20Assembly-blue?style=for-the-badge)
![emu8086](https://img.shields.io/badge/Emulator-emu8086-orange?style=for-the-badge)
![HTML](https://img.shields.io/badge/Visualizer-HTML%20%2B%20JavaScript-e34f26?style=for-the-badge)
![Course](https://img.shields.io/badge/Course-COAL-2ea44f?style=for-the-badge)

<img src="docs/images/demo-normal-run.gif" alt="Animated demo: full 16-cycle run in normal mode" width="900">

*Full 16-cycle run in normal mode: the pump turns ON at 17 %, fills the tank, and turns OFF after it passes 90 %.*

</div>

---

## 📑 Table of Contents

- [Overview](#-overview)
- [Features](#-features)
- [How It Works](#-how-it-works)
- [Program Walkthrough](#-program-walkthrough)
- [Web Dashboard](#-web-dashboard)
- [Results](#-results)
- [8086 Concepts Used](#-8086-concepts-used)
- [How to Run](#-how-to-run)
- [Project Structure](#-project-structure)
- [Project Report](#-project-report)
- [Author](#-author)

---

## 📌 Overview

Water tanks are often filled by hand. That wastes water when a tank overflows and leaves people without water when it runs dry. This project solves that with an **automatic level controller** written directly in **8086 assembly language**.

Over **16 cycles**, the program:

1. Reads the current water level.
2. Decides whether the pump should be **ON** or **OFF** (with hysteresis).
3. Subtracts the water used in that cycle and adds pump inflow.
4. Sends the level to the **LED Display on port 199**.
5. Prints the pump state and any warnings to the screen with **DOS interrupts (`INT 21h`)**.

A companion web page, **AquaCore 8086**, contains a small 8086 interpreter in JavaScript. It reads the real `.asm` source and runs it one instruction at a time, so you can watch the registers, flags, stack and tank change step by step.

<div align="center">
<img src="docs/images/dashboard-complete.png" alt="AquaCore 8086 dashboard after a full run" width="900">

*The AquaCore 8086 dashboard after the program reaches `HLT`.*
</div>

---

## ✨ Features

| Feature | Description |
|---|---|
| 🔁 **Hysteresis pump control** | Pump turns ON at ≤ 20 % and OFF at ≥ 90 %. Between those levels it keeps its last state, so it doesn't switch on and off rapidly. |
| 🚨 **Low-water alarm** | Prints `<-- LOW WATER ALARM` when the level drops to ≤ 15 %. |
| 📈 **Two demand modes** | Normal use, or high use, where `SHL AL, 1` doubles the water used in each cycle. |
| 🔢 **LED display output** | `OUT 199, AX` shows the level on emu8086's LED Display device. |
| 🖥️ **Screen log** | Pump state and level printed every cycle using `INT 21h` functions 2 and 9. |
| 🛡️ **Range limits** | Level never goes below 0 % (carry check) or above 100 %. |
| 🌐 **Step-by-step web visualizer** | Single Step, Next Cycle, Next OUT, Back, Play and Run to HLT, with live registers, flags and stack. |
| 📴 **Works offline** | The dashboard is one self-contained HTML file with no server and no dependencies. |

---

## ⚙️ How It Works

### Control rules

| Condition | Action |
|---|---|
| Level ≤ 20 % | Pump **ON** (refill starts) |
| Level ≥ 90 % | Pump **OFF** (tank nearly full) |
| 20 % < Level < 90 % | Keep the last pump state (hysteresis) |
| Level ≤ 15 % after update | Print **LOW WATER ALARM** |

The alarm point is set **below** the pump-ON point on purpose. Reaching 15 % means the level kept falling even with the pump running, for example under high demand.

### Water level formula (per cycle)

```
level = level − usage[i]  (× 2 in high-demand mode)
        + 15              (only if the pump is ON)
level is kept between 0 and 100
```

### System flowchart

<div align="center">
<img src="docs/images/flowchart.png" alt="Flowchart of the 16-cycle control loop" width="560">
</div>

---

## 🧩 Program Walkthrough

The program is about 150 lines long. It has a data section, a main loop, and **5 procedures**:

| Procedure | What it does |
|---|---|
| `control_pump` | Compares `[level]` with `LOW_MARK` / `HIGH_MARK` and sets `[pump]` |
| `update_level` | Applies usage and inflow, doubles usage in high mode, and keeps the level between 0 and 100 |
| `show_level` | Sends the level to the LED Display with `OUT 199, AX` |
| `print_status` | Prints `PUMP ON` / `PUMP OFF`, the level and any warning |
| `print_num` | Converts `AL` to decimal digits using `DIV`, the stack and `LOOP` |

### Main loop

```asm
start:
    mov al, [start_level]
    mov [level], al
    mov si, offset usage
    mov cx, CYCLES          ; 16 cycles

cycle:
    call control_pump       ; decide pump state from sensor level
    call update_level       ; level = level - usage + inflow
    call show_level         ; OUT 199, AX
    call print_status       ; text on screen
    inc si                  ; next usage value
    loop cycle
```

### Key logic: hysteresis control

```asm
control_pump:
    mov al, [level]
    cmp al, LOW_MARK
    ja check_high
    mov byte ptr [pump], 1  ; level <= LOW -> pump ON
    ret
check_high:
    cmp al, HIGH_MARK
    jb keep_state
    mov byte ptr [pump], 0  ; level >= HIGH -> pump OFF
keep_state:
    ret
```

### Inputs you can change

```asm
start_level db 30   ; initial water level (0 - 100 %)
demand_mode db 0    ; 0 = normal use, 1 = high use (usage x2)
```

---

## 🌐 Web Dashboard

`Water_Tank_Controller.html` is a step-by-step visual copy of the emu8086 program. Each click of **Single Step** runs exactly one assembly instruction, just like Single Step in emu8086.

### Live plant: pump filling the tank

<div align="center">
<img src="docs/images/live-plant-filling.png" alt="Live plant view with pump ON and tank filling" width="850">
</div>

The animated tank shows the `[level]` variable in memory. The LED panel shows the last value sent with `OUT 199`, and the pump card shows `[pump]`.

### Source code and emu8086 screen

<div align="center">
<img src="docs/images/source-and-screen.png" alt="Highlighted source code next to emu8086 screen output" width="850">
</div>

The left panel highlights the **next instruction** to run. The right panel shows the text printed by `INT 21h`.

### Execution controls and CPU state

<div align="center">
<img src="docs/images/execution-and-registers.png" alt="Execution controls, CPU registers, flags and stack" width="340">
</div>

Registers flash when they change. The **ZF** and **CF** flags and the **stack** (for example, the return address pushed by `CALL`) update after every instruction.

| Control | Key | Action |
|---|---|---|
| Single Step | `→` | Run one instruction |
| Next Cycle | `N` | Run until the next `LOOP` cycle |
| Next OUT | `O` | Run until the next `OUT 199` |
| Back | `←` | Go one instruction back |
| Play / Pause | `Space` | Run automatically at the chosen speed |
| Run to HLT | — | Finish the program |
| Reset | `R` | Start over |

### Level chart and cycle log

<div align="center">
<img src="docs/images/chart-and-cycle-log.png" alt="Level per cycle chart and cycle log table" width="850">
</div>

---

## 📊 Results

### Normal use (`start_level = 30`, `demand_mode = 0`)

The pump turns **ON in cycle 3** (level 17 %) and **OFF in cycle 14** (after reaching 91 %). The level stays between 17 % and 91 %, and no alarm is raised.

```
PUMP OFF  level: 25
PUMP OFF  level: 17
PUMP ON   level: 22
PUMP ON   level: 31
PUMP ON   level: 42
PUMP ON   level: 54
PUMP ON   level: 64
PUMP ON   level: 75
PUMP ON   level: 78
PUMP ON   level: 78
PUMP ON   level: 83
PUMP ON   level: 84
PUMP ON   level: 91
PUMP OFF  level: 79
PUMP OFF  level: 70
PUMP OFF  level: 64
Simulation complete.
```

### High use ×2 (`start_level = 30`, `demand_mode = 1`)

The pump turns **ON in cycle 2** and stays ON. Doubled usage is larger than the 15 % inflow, so the level falls to 15 % and the **LOW WATER ALARM** appears.

<div align="center">
<img src="docs/images/demo-high-demand.gif" alt="Animated demo: high-demand mode triggering the low water alarm" width="900">

<br><br>

<img src="docs/images/live-plant-alarm.png" alt="Live plant in LOW ALARM state" width="850">
</div>

### Both modes compared

<div align="center">
<img src="docs/images/results-chart.png" alt="Level per cycle in normal and high demand modes" width="780">
</div>

> **Note:** `TANK FULL` never appears with the given usage values, because the pump stops at 90 % before the level can reach 100 %. The check is kept in the code for other inputs.

---

## 🧠 8086 Concepts Used

| 8086 concept | Where it is used |
|---|---|
| Unsigned conditional jumps (`JA`, `JB`, `JBE`, `JNC`, `JNE`) | Pump decisions and range checks |
| Procedures (`CALL` / `RET`) | 5 procedures, one job each |
| `LOOP` instruction | Main 16-cycle loop and digit printing |
| Stack (`PUSH` / `POP`) | Saving `CX` and reversing digits when printing |
| Arrays and indirect addressing | `usage` array read through `[SI]` |
| Shift instruction | `SHL AL, 1` doubles usage in high-demand mode |
| Division | `DIV BL` splits a number into decimal digits |
| Port I/O | `OUT 199, AX` sends the level to the LED Display |
| DOS interrupts | `INT 21h` functions 2 (character) and 9 (string) |
| Assembler constants | `EQU` for `LOW_MARK`, `HIGH_MARK`, `ALARM_MARK`, `INFLOW`, `CYCLES` |

---

## 🚀 How to Run

### Option 1 — emu8086

1. Open `Water_Tank_Controller.asm` in **emu8086**.
2. (Optional) Change `start_level` and `demand_mode` at the top of the file.
3. Click **Compile**, then **Emulate**. The **LED Display** opens automatically (`#start=led_display.exe#`).
4. Click **Run**, or use **Single Step** to go one instruction at a time.

### Option 2 — Web dashboard

1. Open `Water_Tank_Controller.html` in any modern browser. No install or internet connection is needed.
2. Set `start_level` with the slider and choose **Normal use** or **High use ×2**.
3. Press **Single Step**, **Play** or **Run to HLT** to watch the program run.
4. Click **Download .asm** to get the matching source file for emu8086.

<div align="center">
<img src="docs/images/dashboard-ready.png" alt="Dashboard in its starting READY state" width="900">

*Starting state: ready to step through the program.*
</div>

> **Tip:** Run emu8086 and the web page side by side with the same inputs. Press Single Step in both, and the highlighted line, registers and output will match.

---

## 📁 Project Structure

```
Computer-Organization-And-Assembly-Language_Project/
├── Water_Tank_Controller.asm      # 8086 assembly source (emu8086)
├── Water_Tank_Controller.html     # AquaCore 8086 interactive web visualizer
├── docs/
│   ├── Project_Report.pdf         # Full project report
│   └── images/                    # Screenshots, GIFs and figures used in this README
└── README.md
```

---

## 📄 Project Report

The full report covers the abstract, objectives, system design, implementation, web visualizer, testing and the complete source code listing.

<div align="center">
<a href="docs/Project_Report.pdf"><img src="docs/images/report-cover.png" alt="Project report cover page" width="520"></a>

**[📥 Open the Project Report (PDF)](docs/Project_Report.pdf)**
</div>

---

## 👤 Author

<div align="center">

**Hasnain Qazi**
SAP ID: 82739 · BS (AI)
Riphah International University, Islamabad

*Computer Organization and Assembly Language (COAL) — submitted to Ubaid Jadoon*

</div>
