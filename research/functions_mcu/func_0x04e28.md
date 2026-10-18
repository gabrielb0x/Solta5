# func_0x04e28

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080004e28) | `0x00004e28` |
| code size | 8 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- `func_0x05000` (0x00005000, bl)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  04e28:  push {r4, lr}                     
  04e2a:  bl #0x5000                        -> func_0x05000
  04e2e:  pop {r4, pc}                      
```
