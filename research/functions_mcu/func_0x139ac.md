# func_0x139ac

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800139ac) | `0x000139ac` |
| code size | 14 B |
| region | code E (UART init/driver: 0x12d90/0x1302c) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- `func_0x13c78` (0x00013c78, bl)

## Callers (callers / xrefs)

- `func_0x11de8` (bl @0x00011ef2)
- `func_0x11de8` (bl @0x00012044)


## Disassembly

```asm
  139ac:  push {r3, lr}                     
  139ae:  movs r0, #3                       
  139b0:  str r0, [sp]                      
  139b2:  mov r0, sp                        
  139b4:  bl #0x13c78                       -> func_0x13c78
  139b8:  pop {r3, pc}                      
```
