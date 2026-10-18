# func_0x177d6

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800177d6) | `0x000177d6` |
| code size | 8 B |
| region | code G |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x173bc (b, outside function list)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  177d6:  push {r0, r1, r3, r6, lr}         
  177d8:  strh r0, [r5, #0x28]              
  177da:  str r5, [sp, #0x24]               
  177dc:  b #0x173bc                        -> 0x173bc (outside function list)
```
