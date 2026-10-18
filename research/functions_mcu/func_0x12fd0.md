# func_0x12fd0

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080012fd0) | `0x00012fd0` |
| code size | 8 B |
| region | code E (UART init/driver: 0x12d90/0x1302c) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- `func_0x12b50` (0x00012b50, bl)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  12fd0:  push {r4, lr}                     
  12fd2:  bl #0x12b50                       -> func_0x12b50
  12fd6:  pop {r4, pc}                      
```
