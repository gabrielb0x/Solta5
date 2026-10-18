# func_0x12fd8

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080012fd8) | `0x00012fd8` |
| code size | 8 B |
| region | code E (UART init/driver: 0x12d90/0x1302c) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- `func_0x12d90` (0x00012d90, bl)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  12fd8:  push {r4, lr}                     
  12fda:  bl #0x12d90                       -> func_0x12d90
  12fde:  pop {r4, pc}                      
```
