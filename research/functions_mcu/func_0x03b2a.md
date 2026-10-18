# func_0x03b2a

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080003b2a) | `0x00003b2a` |
| code size | 20 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- `func_0x0a788` (0x0000a788, bl)
- `func_0x0c304` (0x0000c304, bl)
- `func_0x12aec` (0x00012aec, bl)
- `func_0x14924` (0x00014924, bl)

## Callers (callers / xrefs)

- `func_0x01df4` (bl @0x00001e22)


## Disassembly

```asm
  03b2a:  push {r4, lr}                     
  03b2c:  bl #0xc304                        -> func_0x0c304
  03b30:  bl #0x12aec                       -> func_0x12aec
  03b34:  bl #0xa788                        -> func_0x0a788
  03b38:  bl #0x14924                       -> func_0x14924
  03b3c:  pop {r4, pc}                      
```
