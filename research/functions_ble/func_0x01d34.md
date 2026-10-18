# func_0x01d34

| | |
|---|---|
| offset in file | `0x01d34` |
| vaddr (base 0x01800000) | `0x01801d34` |
 | code size | 28 B |
| region | header + bootloader (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x00200164 — RAM (r0)

## Calls (callees)

- `func_0x00438` (0x01800438, bl)
- 0x01802d20 (bl, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  01801d34:  push {r4, lr}                     
  01801d36:  bl #0x1802d20                     -> 0x02d20 (outside function list)
  01801d3a:  cmp r0, #4                        
  01801d3c:  blo #0x1801d4c                    
  01801d3e:  ldr r0, [pc, #0x9c]               (RAM)
  01801d40:  ldrb.w r0, [r0, #0x1e9]           
  01801d44:  lsls r0, r0, #0x1c                
  01801d46:  bpl #0x1801d4c                    
  01801d48:  bl #0x1800438                     -> func_0x00438
  01801d4c:  movs r0, #0                       
  01801d4e:  pop {r4, pc}                      
  ; --- literal pool @0x01ddc (1 words) - OUTSIDE function bounds ---
  01ddc:  .word 0x00200164  ; RAM
```
