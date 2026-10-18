# func_0x004e0

| | |
|---|---|
| offset in file | `0x004e0` |
| vaddr (base 0x01800000) | `0x018004e0` |
 | code size | 32 B |
| region | header + bootloader (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x00202044 — RAM (r0)

## Calls (callees)

- 0x01802a1e (bl, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  018004e0:  push {r4, lr}                     
  018004e2:  mov r4, r2                        
  018004e4:  ldr r0, [pc, #0x3e4]              (RAM)
  018004e6:  movs r2, #1                       
  018004e8:  add.w r0, r0, r4, lsl #2          
  018004ec:  lsls r1, r2, #9                   
  018004ee:  ldr.w r0, [r0, #0x210]            
  018004f2:  bl #0x1802a1e                     -> 0x02a1e (outside function list)
  018004f6:  mov r0, r4                        
  018004f8:  pop.w {r4, lr}                    
  018004fc:  b.w #0x1802a28                    
  ; --- literal pool @0x008cc (1 words) - OUTSIDE function bounds ---
  008cc:  .word 0x00202044  ; RAM
```
