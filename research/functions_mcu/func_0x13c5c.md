# func_0x13c5c

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080013c5c) | `0x00013c5c` |
| code size | 18 B |
| region | code E (UART init/driver: 0x12d90/0x1302c) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x20000cac — RAM (r1)
- 0x20003084 — RAM (r0)

## Calls (callees)

- 0x011d6 (bl, outside function list)

## Callers (callers / xrefs)

- `func_0x01df4` (bl @0x00001dfa)


## Disassembly

```asm
  13c5c:  push {r4, lr}                     
  13c5e:  movs r1, #0x4b                    
  13c60:  ldr r0, [pc, #0xc]                -> RAM
  13c62:  bl #0x11d6                        -> 0x011d6 (outside function list)
  13c66:  movs r0, #1                       
  13c68:  ldr r1, [pc, #8]                  -> RAM
  13c6a:  strb r0, [r1]                     
  13c6c:  pop {r4, pc}                      
  ; --- literal pool @0x13c70 (2 words) - OUTSIDE function bounds ---
  13c70:  .word 0x20003084  ; RAM
  13c74:  .word 0x20000cac  ; RAM
```
