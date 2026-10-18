# func_0x05dbc

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080005dbc) | `0x00005dbc` |
| code size | 22 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40003000 - peripheral (r1)

## Calls (callees)

- `func_0x02d5c` (0x00002d5c, bl)
- `func_0x0c20c` (0x0000c20c, bl)

## Callers (callers / xrefs)

- `func_0x11de8` (bl @0x000120e4)
- `func_0x11de8` (bl @0x0001214a)
- `func_0x11de8` (bl @0x000122e8)


## Disassembly

```asm
  05dbc:  push {r4, lr}                     
  05dbe:  movw r0, #0xaaaa                  
  05dc2:  ldr r1, [pc, #0x10]               -> peripheral
  05dc4:  str r0, [r1]                      
  05dc6:  bl #0x2d5c                        -> func_0x02d5c
  05dca:  movs r0, #4                       
  05dcc:  bl #0xc20c                        -> func_0x0c20c
  05dd0:  pop {r4, pc}                      
  ; --- literal pool @0x05dd4 (1 words) - OUTSIDE function bounds ---
  05dd4:  .word 0x40003000  ; peripheral
```
