# func_0x0bf4c

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000bf4c) | `0x0000bf4c` |
| code size | 12 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- `func_0x0d878` (0x0000d878, bl)
- `func_0x0ddc4` (0x0000ddc4, bl)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  0bf4c:  push {r4, lr}                     
  0bf4e:  bl #0xd878                        -> func_0x0d878
  0bf52:  bl #0xddc4                        -> func_0x0ddc4
  0bf56:  pop {r4, pc}                      
```
