# func_0x0310c

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000310c) | `0x0000310c` |
| code size | 68 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x0c29c (bl, outside function list)
- 0x0c5f0 (bl, outside function list)
- 0x0c664 (bl, outside function list)
- `func_0x0c6a4` (0x0000c6a4, bl)
- 0x0c6e4 (bl, outside function list)
- 0x0c6fc (bl, outside function list)
- `func_0x0c858` (0x0000c858, bl)
- `func_0x0ce70` (0x0000ce70, bl)

## Callers (callers / xrefs)

- `func_0x0ced0` (bl @0x0000ced2)


## Disassembly

```asm
  0310c:  push {r4, lr}                     
  0310e:  movs r1, #1                       
  03110:  lsls r0, r1, #0x1c                
  03112:  bl #0xc664                        -> 0x0c664 (outside function list)
  03116:  movs r1, #1                       
  03118:  mov r0, r1                        
  0311a:  bl #0xc6a4                        -> func_0x0c6a4
  0311e:  movs r0, #1                       
  03120:  bl #0xc29c                        -> 0x0c29c (outside function list)
  03124:  movs r0, #0                       
  03126:  bl #0xc6fc                        -> 0x0c6fc (outside function list)
  0312a:  movs r0, #1                       
  0312c:  bl #0xc6e4                        -> 0x0c6e4 (outside function list)
  03130:  nop                               
  03132:  movs r0, #0x61                    
  03134:  bl #0xc858                        -> func_0x0c858
  03138:  cmp r0, #0                        
  0313a:  beq #0x3132                       
  0313c:  mov.w r0, #0x200                  
  03140:  bl #0xc5f0                        -> 0x0c5f0 (outside function list)
  03144:  movs r0, #1                       
  03146:  bl #0xc6fc                        -> 0x0c6fc (outside function list)
  0314a:  bl #0xce70                        -> func_0x0ce70
  0314e:  pop {r4, pc}                      
```
