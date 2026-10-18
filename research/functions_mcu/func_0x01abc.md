# func_0x01abc

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080001abc) | `0x00001abc` |
| code size | 12 B |
| region | code A |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- `func_0x019f4` (0x000019f4, bl)
- `func_0x01a68` (0x00001a68, bl)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  01abc:  push {r4, lr}                     
  01abe:  bl #0x1a68                        -> func_0x01a68
  01ac2:  bl #0x19f4                        -> func_0x019f4
  01ac6:  pop {r4, pc}                      
```
