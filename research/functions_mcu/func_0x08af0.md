# func_0x08af0

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080008af0) | `0x00008af0` |
| code size | 6 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x20000a73 — RAM (r0)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- `func_0x08bec` (bl @0x00008c1e)
- `func_0x08bec` (bl @0x00008d18)
- `func_0x1395c` (bl @0x00013968)


## Disassembly

```asm
  08af0:  ldr r0, [pc, #4]                  -> RAM
  08af2:  ldrb r0, [r0]                     
  08af4:  bx lr                             
  ; --- literal pool @0x08af8 (1 words) - OUTSIDE function bounds ---
  08af8:  .word 0x20000a73  ; RAM
```
