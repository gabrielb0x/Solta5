# func_0x00b80

| | |
|---|---|
| offset in file | `0x00b80` |
| vaddr (base 0x01800000) | `0x01800b80` |
 | code size | 30 B |
| region | header + bootloader (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x00202d18 — RAM (r0)
- 0x40051000 - peripheral (r0)

## Calls (callees)

- 0x01802ba4 (bl, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  01800b80:  push {r4, lr}                     
  01800b82:  bl #0x1802ba4                     -> 0x02ba4 (outside function list)
  01800b86:  ldr r0, [pc, #0x1a8]              (RAM)
  01800b88:  ldrb r0, [r0, #4]                 
  01800b8a:  cmp r0, #0                        
  01800b8c:  bne #0x1800b9c                    
  01800b8e:  ldr r0, [pc, #0x1b8]              (peripheral)
  01800b90:  ldrh.w r1, [r0, #0x28a]           
  01800b94:  bic r1, r1, #0x10                 
  01800b98:  strh.w r1, [r0, #0x28a]           
  01800b9c:  pop {r4, pc}                      
  ; --- literal pool @0x00d30 (1 words) - OUTSIDE function bounds ---
  00d30:  .word 0x00202d18  ; RAM
  ; --- literal pool @0x00d48 (1 words) - OUTSIDE function bounds ---
  00d48:  .word 0x40051000  ; peripheral
```
