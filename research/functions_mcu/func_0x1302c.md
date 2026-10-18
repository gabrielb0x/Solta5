# func_0x1302c

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08001302c) | `0x0001302c` |
| code size | 134 B |
| region | code E (UART init/driver: 0x12d90/0x1302c) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40004400 - peripheral (r0)
- 0x40004800 - peripheral (r0)
- 0x40013800 - peripheral (r0)
- 0x40015000 - peripheral (r0)
- 0x40015400 - peripheral (r0)

## Calls (callees)

- `func_0x0c684` (0x0000c684, bl)
- `func_0x0c6c4` (0x0000c6c4, bl)
- 0x130b0 (b, outside function list)

## Callers (callers / xrefs)

- `func_0x02a6c` (bl @0x00002a72)


## Internal blocks (b/b.w/cbz targets inside the function; loop headers excluded)

- `0x1304a..0x13064` (26 B); targets from: 0x13034
- `0x13064..0x1307e` (26 B); targets from: 0x1304e
- `0x1307e..0x13098` (26 B); targets from: 0x13068
- `0x13098..0x130b0` (24 B); targets from: 0x13082
- `0x130b0..0x130b2` (2 B); targets from: 0x13048, 0x13062, 0x1307c, 0x13096…

## Disassembly

```asm
  1302c:  push {r4, lr}                     
  1302e:  mov r4, r0                        
  13030:  ldr r0, [pc, #0x80]               -> peripheral
  13032:  cmp r4, r0                        
  13034:  bne #0x1304a                      
  13036:  movs r1, #1                       
  13038:  lsls r0, r1, #0xe                 
  1303a:  bl #0xc6c4                        -> func_0x0c6c4
  1303e:  movs r1, #0                       
  13040:  mov.w r0, #0x4000                 
  13044:  bl #0xc6c4                        -> func_0x0c6c4
  13048:  b #0x130b0                        -> 0x130b0 (outside function list)
  1304a:  ldr r0, [pc, #0x6c]               -> peripheral
  1304c:  cmp r4, r0                        
  1304e:  bne #0x13064                      
  13050:  movs r1, #1                       
  13052:  lsls r0, r1, #0x11                
  13054:  bl #0xc684                        -> func_0x0c684
  13058:  movs r1, #0                       
  1305a:  mov.w r0, #0x20000                
  1305e:  bl #0xc684                        -> func_0x0c684
  13062:  b #0x130b0                        -> 0x130b0 (outside function list)
  13064:  ldr r0, [pc, #0x54]               -> peripheral
  13066:  cmp r4, r0                        
  13068:  bne #0x1307e                      
  1306a:  movs r1, #1                       
  1306c:  lsls r0, r1, #0x12                
  1306e:  bl #0xc684                        -> func_0x0c684
  13072:  movs r1, #0                       
  13074:  mov.w r0, #0x40000                
  13078:  bl #0xc684                        -> func_0x0c684
  1307c:  b #0x130b0                        -> 0x130b0 (outside function list)
  1307e:  ldr r0, [pc, #0x40]               -> peripheral
  13080:  cmp r4, r0                        
  13082:  bne #0x13098                      
  13084:  movs r1, #1                       
  13086:  lsls r0, r1, #0x11                
  13088:  bl #0xc6c4                        -> func_0x0c6c4
  1308c:  movs r1, #0                       
  1308e:  mov.w r0, #0x20000                
  13092:  bl #0xc6c4                        -> func_0x0c6c4
  13096:  b #0x130b0                        -> 0x130b0 (outside function list)
  13098:  ldr r0, [pc, #0x28]               -> peripheral
  1309a:  cmp r4, r0                        
  1309c:  bne #0x130b0                      
  1309e:  movs r1, #1                       
  130a0:  lsls r0, r1, #0x12                
  130a2:  bl #0xc6c4                        -> func_0x0c6c4
  130a6:  movs r1, #0                       
  130a8:  mov.w r0, #0x40000                
  130ac:  bl #0xc6c4                        -> func_0x0c6c4
  130b0:  pop {r4, pc}                      
  ; --- literal pool @0x130b4 (5 words) - OUTSIDE function bounds ---
  130b4:  .word 0x40013800  ; peripheral
  130b8:  .word 0x40004400  ; peripheral
  130bc:  .word 0x40004800  ; peripheral
  130c0:  .word 0x40015000  ; peripheral
  130c4:  .word 0x40015400  ; peripheral
```
