# func_0x04e30

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080004e30) | `0x00004e30` |
| code size | 8 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- `func_0x04fc0` (0x00004fc0, bl)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  04e30:  push {r4, lr}                     
  04e32:  bl #0x4fc0                        -> func_0x04fc0
  04e36:  pop {r4, pc}                      
```
