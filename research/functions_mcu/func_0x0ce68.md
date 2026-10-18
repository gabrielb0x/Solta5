# func_0x0ce68

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000ce68) | `0x0000ce68` |
| code size | 8 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- `func_0x03168` (0x00003168, bl)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  0ce68:  push {r4, lr}                     
  0ce6a:  bl #0x3168                        -> func_0x03168
  0ce6e:  pop {r4, pc}                      
```
