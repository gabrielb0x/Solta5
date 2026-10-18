# func_0x01d50

| | |
|---|---|
| offset in file | `0x01d50` |
| vaddr (base 0x01800000) | `0x01801d50` |
 | code size | 26 B |
| region | header + bootloader (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x002011f4 — RAM (r4)

## Calls (callees)

- 0x01802d2a (bl, outside function list)
- 0x01802d34 (bl, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  01801d50:  push {r4, lr}                     
  01801d52:  ldr r4, [pc, #0x8c]               (RAM)
  01801d54:  movs r2, #0                       
  01801d56:  str r2, [r4]                      
  01801d58:  bl #0x1802d2a                     -> 0x02d2a (outside function list)
  01801d5c:  subw r0, pc, #0xf                 
  01801d60:  str r0, [r4]                      
  01801d62:  bl #0x1802d34                     -> 0x02d34 (outside function list)
  01801d66:  movs r0, #1                       
  01801d68:  pop {r4, pc}                      
  ; --- literal pool @0x01de0 (1 words) - OUTSIDE function bounds ---
  01de0:  .word 0x002011f4  ; RAM
```
