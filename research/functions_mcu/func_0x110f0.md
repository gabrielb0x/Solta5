# func_0x110f0

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800110f0) | `0x000110f0` |
| code size | 10 B |
| region | code D (0x11894 tbb machine, 0x11cb4 OTA-init) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- `func_0x05b8c` (0x00005b8c, bl)

## Callers (callers / xrefs)

- `func_0x11de8` (bl @0x00012170)


## Disassembly

```asm
  110f0:  push {r4, lr}                     
  110f2:  movs r0, #0                       
  110f4:  bl #0x5b8c                        -> func_0x05b8c
  110f8:  pop {r4, pc}                      
```
