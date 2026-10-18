# func_0x128c8

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800128c8) | `0x000128c8` |
| code size | 18 B |
| region | code E (UART init/driver: 0x12d90/0x1302c) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x20000044 — RAM (r0)
- 0x2000004a — RAM (r2)

## Calls (callees)

- `func_0x050b0` (0x000050b0, bl)
- `func_0x1093c` (0x0001093c, bl)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  128c8:  push {lr}                         
  128ca:  ldr r2, [pc, #0x10]               -> RAM
  128cc:  movs r1, #2                       
  128ce:  ldr r0, [pc, #0x10]               -> RAM
  128d0:  bl #0x50b0                        -> func_0x050b0
  128d4:  bl #0x1093c                       -> func_0x1093c
  128d8:  pop {pc}                          
  ; --- literal pool @0x128dc (2 words) - OUTSIDE function bounds ---
  128dc:  .word 0x2000004a  ; RAM
  128e0:  .word 0x20000044  ; RAM
```
