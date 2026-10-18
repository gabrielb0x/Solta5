# func_0x03b20

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080003b20) | `0x00003b20` |
| code size | 10 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- `func_0x01bdc` (0x00001bdc, bl)

## Callers (callers / xrefs)

- `func_0x01cf6` (bl @0x00001d0e)


## Disassembly

```asm
  03b20:  push {r4, lr}                     
  03b22:  movs r0, #0x9a                    
  03b24:  bl #0x1bdc                        -> func_0x01bdc
  03b28:  pop {r4, pc}                      
```
