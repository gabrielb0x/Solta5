# func_0x01e20

| | |
|---|---|
| offset in file | `0x01e20` |
| vaddr (base 0x01800000) | `0x01801e20` |
 | code size | 22 B |
| region | header + bootloader (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x00200164 — RAM (r1)

## Calls (callees)

- 0x01802d3e (bl, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  01801e20:  push {r4, lr}                     
  01801e22:  bl #0x1802d3e                     -> 0x02d3e (outside function list)
  01801e26:  ldr r1, [pc, #0x1dc]              (RAM)
  01801e28:  movs r0, #0x94                    
  01801e2a:  strb.w r0, [r1, #0xc5]            
  01801e2e:  pop.w {r4, lr}                    
  01801e32:  b.w #0x1802d48                    
  ; --- literal pool @0x02004 (1 words) - OUTSIDE function bounds ---
  02004:  .word 0x00200164  ; RAM
```
