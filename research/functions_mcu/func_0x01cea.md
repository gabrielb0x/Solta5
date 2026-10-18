# func_0x01cea

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080001cea) | `0x00001cea` |
| code size | 12 B |
| region | code A |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- `func_0x01fe0` (0x00001fe0, bl)
- `func_0x020d8` (0x000020d8, bl)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  01cea:  push {r4, lr}                     
  01cec:  bl #0x1fe0                        -> func_0x01fe0
  01cf0:  bl #0x20d8                        -> func_0x020d8
  01cf4:  pop {r4, pc}                      
```
