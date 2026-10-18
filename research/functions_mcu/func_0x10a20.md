# func_0x10a20

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080010a20) | `0x00010a20` |
| code size | 8 B |
| region | code C |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x112bc (bl, outside function list)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  10a20:  push {r4, lr}                     
  10a22:  bl #0x112bc                       -> 0x112bc (outside function list)
  10a26:  pop {r4, pc}                      
```
