# func_0x030e0

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800030e0) | `0x000030e0` |
| code size | 44 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x030f2 (b, outside function list)
- 0x030f8 (b, outside function list)
- 0x0c124 (bl, outside function list)
- 0x0c664 (bl, outside function list)
- `func_0x10ba0` (0x00010ba0, bl)
- `func_0x10cdc` (0x00010cdc, bl)

## Callers (callers / xrefs)

- `func_0x03034` (bl @0x00003036)
- `func_0x05cd0` (bl @0x00005d6e)


## Disassembly

```asm
  030e0:  push {r4, lr}                     
  030e2:  movs r0, #0                       
  030e4:  cbz r0, #0x30ec                   
  030e6:  cmp r0, #1                        
  030e8:  bne #0x30f8                       
  030ea:  b #0x30f2                         -> 0x030f2 (outside function list)
  030ec:  bl #0x10cdc                       -> func_0x10cdc
  030f0:  b #0x30f8                         -> 0x030f8 (outside function list)
  030f2:  bl #0x10ba0                       -> func_0x10ba0
  030f6:  nop                               
  030f8:  nop                               
  030fa:  movs r1, #1                       
  030fc:  lsls r0, r1, #0x1c                
  030fe:  bl #0xc664                        -> 0x0c664 (outside function list)
  03102:  mov.w r0, #0x400                  
  03106:  bl #0xc124                        -> 0x0c124 (outside function list)
  0310a:  pop {r4, pc}                      
```
