# func_0x01dec

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080001dec) | `0x00001dec` |
| code size | 8 B |
| region | code A |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- `func_0x029e8` (0x000029e8, bl)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  01dec:  push {r4, lr}                     
  01dee:  bl #0x29e8                        -> func_0x029e8
  01df2:  pop {r4, pc}                      
```
