# func_0x1072a

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08001072a) | `0x0001072a` |
| code size | 6 B |
| region | code C |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- `func_0x10870` (bl @0x000108ca)


## Disassembly

```asm
  1072a:  mov r1, r0                        
  1072c:  ldrh r0, [r1, #0xc]               
  1072e:  bx lr                             
```
