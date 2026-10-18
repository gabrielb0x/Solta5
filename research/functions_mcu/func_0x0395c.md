# func_0x0395c

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000395c) | `0x0000395c` |
| code size | 10 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- `func_0x0d298` (0x0000d298, bl)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  0395c:  push {r4, lr}                     
  0395e:  movs r0, #0                       
  03960:  bl #0xd298                        -> func_0x0d298
  03964:  pop {r4, pc}                      
```
