# func_0x02a5c

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080002a5c) | `0x00002a5c` |
| code size | 16 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- `func_0x01bdc` (0x00001bdc, bl)

## Callers (callers / xrefs)

- `func_0x01fe0` (bl @0x00002064)
- `func_0x020d8` (bl @0x00002110)
- `func_0x09b08` (bl @0x00009b0e)


## Disassembly

```asm
  02a5c:  push {r4, lr}                     
  02a5e:  movs r4, #1                       
  02a60:  movs r0, #0x9a                    
  02a62:  bl #0x1bdc                        -> func_0x01bdc
  02a66:  ands r4, r0                       
  02a68:  mov r0, r4                        
  02a6a:  pop {r4, pc}                      
```
