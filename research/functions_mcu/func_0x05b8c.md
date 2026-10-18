# func_0x05b8c

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080005b8c) | `0x00005b8c` |
| code size | 10 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- `func_0x04de0` (0x00004de0, bl)

## Callers (callers / xrefs)

- `func_0x110f0` (bl @0x000110f4)


## Disassembly

```asm
  05b8c:  push {r4, lr}                     
  05b8e:  mov r4, r0                        
  05b90:  bl #0x4de0                        -> func_0x04de0
  05b94:  pop {r4, pc}                      
```
