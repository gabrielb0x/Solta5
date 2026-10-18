# func_0x024a4

| | |
|---|---|
| offset in file | `0x024a4` |
| vaddr (base 0x01800000) | `0x018024a4` |
 | code size | 42 B |
| region | header + bootloader (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x00200164 — RAM (r0)
- 0x0020696c — RAM (r0)

## Calls (callees)

- 0x01802e42 (bl, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  018024a4:  push {r2, r3, r4, lr}             
  018024a6:  ldr r0, [pc, #0x50]               (RAM)
  018024a8:  ldrb.w r0, [r0, #0x1c0]           
  018024ac:  cbz r0, #0x18024ca                
  018024ae:  subw r2, pc, #0xf                 
  018024b2:  movs r1, #0                       
  018024b4:  strd r1, r2, [sp]                 
  018024b8:  mov.w r1, #0x3e8                  
  018024bc:  smulbb r3, r0, r1                 
  018024c0:  movs r2, #5                       
  018024c2:  adr r1, #0x84                     
  018024c4:  ldr r0, [pc, #0x7c]               (RAM)
  018024c6:  bl #0x1802e42                     -> 0x02e42 (outside function list)
  018024ca:  movs r0, #0                       
  018024cc:  pop {r2, r3, r4, pc}              
  ; --- literal pool @0x024f8 (1 words) - OUTSIDE function bounds ---
  024f8:  .word 0x00200164  ; RAM
  ; --- literal pool @0x02544 (1 words) - OUTSIDE function bounds ---
  02544:  .word 0x0020696c  ; RAM
```
