# func_0x02d14

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080002d14) | `0x00002d14` |
| code size | 8 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- `func_0x09678` (0x00009678, bl)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  02d14:  push {r4, lr}                     
  02d16:  bl #0x9678                        -> func_0x09678
  02d1a:  pop {r4, pc}                      
```
