# func_0x04e38

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080004e38) | `0x00004e38` |
| code size | 4 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- `func_0x04fc0` (bl @0x00004fd0)
- `func_0x05000` (bl @0x00005014)


## Disassembly

```asm
  04e38:  str r0, [r1, #4]                  
  04e3a:  bx lr                             
```
