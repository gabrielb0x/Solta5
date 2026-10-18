# func_0x036f4

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800036f4) | `0x000036f4` |
| code size | 12 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x03b00 (bl, outside function list)
- 0x10900 (bl, outside function list)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  036f4:  push {r4, lr}                     
  036f6:  bl #0x10900                       -> 0x10900 (outside function list)
  036fa:  bl #0x3b00                        -> 0x03b00 (outside function list)
  036fe:  pop {r4, pc}                      
```
