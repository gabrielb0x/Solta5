# func_0x090e8

| | |
|---|---|
| offset in file | `0x090e8` |
| vaddr (base 0x01800000) | `0x018090e8` |
 | code size | 34 B |
| region | flash driver / OTA code (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x00200164 — RAM (r0)
- 0x002005bc — RAM (r2)

## Calls (callees)

- 0x0162811c (bl, outside function list)
- 0x01808cbc (b, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  018090e8:  push {r4, lr}                     
  018090ea:  bl #0x162811c                     
  018090ee:  ldr r0, [pc, #0x194]              (RAM)
  018090f0:  ldrb.w r0, [r0, #0x147]           
  018090f4:  lsls r0, r0, #0x18                
  018090f6:  bmi #0x1809108                    
  018090f8:  ldr r2, [pc, #0x18c]              (RAM)
  018090fa:  movw r1, #0x3a14                  
  018090fe:  movs r0, #0x26                    
  01809100:  ldr r2, [r2]                      
  01809102:  pop.w {r4, lr}                    
  01809106:  bx r2                             
  01809108:  b #0x1808cbc                      -> 0x08cbc (outside function list)
  ; --- literal pool @0x09284 (2 words) - OUTSIDE function bounds ---
  09284:  .word 0x00200164  ; RAM
  09288:  .word 0x002005bc  ; RAM
```
