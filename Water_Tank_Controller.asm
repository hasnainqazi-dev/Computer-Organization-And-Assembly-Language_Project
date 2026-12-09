; WATER TANK LEVEL CONTROLLER - COAL / EMU8086
; Hasnain Qazi 82739
; Device: LED Display (port 199) shows water level in %.
; Screen prints pump state + warnings every cycle.
; Edit start_level / demand_mode, compile, Emulate, Run or Single Step.
; Pump turns ON at level <= 20 %, OFF at level >= 90 % (hysteresis).

#start=led_display.exe#
name "TANKCTRL"
org 100h
jmp start

; ---------------- user inputs ----------------
start_level db 30          ; initial water level (0 - 100 %)
demand_mode db 0           ; 0 = normal use, 1 = high use (usage x2)

; ---------------- constants ------------------
LOW_MARK    equ 20         ; pump starts at or below this
HIGH_MARK   equ 90         ; pump stops at or above this
ALARM_MARK  equ 15         ; low-water alarm at or below this
INFLOW      equ 15         ; % added per cycle while pump is ON
CYCLES      equ 16

; ---------------- variables ------------------
level   db 0
pump    db 0               ; 0 = OFF, 1 = ON
usage   db 5, 8, 10, 6, 4, 3, 5, 4, 12, 15, 10, 14, 8, 12, 9, 6

msg_on    db 'PUMP ON   level: $'
msg_off   db 'PUMP OFF  level: $'
msg_low   db '  <-- LOW WATER ALARM$'
msg_full  db '  <-- TANK FULL$'
msg_end   db 'Simulation complete.$'
newline   db 0Dh, 0Ah, '$'

; =============== main program ================
start:
    mov al, [start_level]
    mov [level], al
    mov si, offset usage
    mov cx, CYCLES

cycle:
    call control_pump      ; decide pump state from sensor level
    call update_level      ; level = level - usage + inflow
    call show_level        ; OUT 199, AX
    call print_status      ; text on screen
    inc si                 ; next usage value
    loop cycle

    lea dx, msg_end
    mov ah, 9
    int 21h
    hlt

; ------- pump control with hysteresis --------
control_pump:
    mov al, [level]
    cmp al, LOW_MARK
    ja check_high
    mov byte ptr [pump], 1 ; level <= LOW -> pump ON
    ret
check_high:
    cmp al, HIGH_MARK
    jb keep_state
    mov byte ptr [pump], 0 ; level >= HIGH -> pump OFF
keep_state:
    ret

; ------- water level physics -----------------
update_level:
    mov al, [si]           ; water used this cycle
    cmp byte ptr [demand_mode], 1
    jne normal_use
    shl al, 1              ; high demand doubles usage
normal_use:
    mov bl, [level]
    sub bl, al
    jnc not_empty
    mov bl, 0              ; cannot go below 0 %
not_empty:
    cmp byte ptr [pump], 1
    jne save_level
    add bl, INFLOW
    cmp bl, 100
    jbe save_level
    mov bl, 100            ; cannot go above 100 %
save_level:
    mov [level], bl
    ret

; ------- send level to LED display -----------
show_level:
    xor ax, ax
    mov al, [level]
    out 199, ax
    ret

; ------- print pump state and warnings -------
print_status:
    push cx
    lea dx, msg_off
    cmp byte ptr [pump], 1
    jne print_state
    lea dx, msg_on
print_state:
    mov ah, 9
    int 21h
    mov al, [level]
    call print_num
    cmp byte ptr [level], ALARM_MARK
    ja check_full
    lea dx, msg_low
    mov ah, 9
    int 21h
    jmp end_line
check_full:
    cmp byte ptr [level], 100
    jne end_line
    lea dx, msg_full
    mov ah, 9
    int 21h
end_line:
    lea dx, newline
    mov ah, 9
    int 21h
    pop cx
    ret

; ------- print AL as decimal number ----------
print_num:
    xor ah, ah
    mov bl, 10
    xor cx, cx
next_digit:
    div bl                 ; AL = quotient, AH = remainder
    mov dl, ah
    push dx
    inc cx
    xor ah, ah
    cmp al, 0
    jne next_digit
print_digit:
    pop dx
    add dl, '0'
    mov ah, 2
    int 21h
    loop print_digit
    ret
