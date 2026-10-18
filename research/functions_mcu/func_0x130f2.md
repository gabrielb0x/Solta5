# func_0x130f2

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800130f2) | `0x000130f2` |
| code size | 80 B |
| region | code E (UART init/driver: 0x12d90/0x1302c) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x1312e (b, outside function list)
- 0x13144 (b, outside function list)

## Callers (callers / xrefs)

- `func_0x12b50` (bl @0x00012b5c)
- `func_0x12d90` (bl @0x00012d9c)


## Internal blocks (b/b.w/cbz targets inside the function; loop headers excluded)

- `0x13108..0x13120` (24 B); targets from: 0x13104
- `0x13120..0x1312a` (10 B); targets from: 0x13118
- `0x1312a..0x1312e` (4 B); targets from: 0x13122
- `0x1312e..0x13142` (20 B); targets from: 0x1311e, 0x13128

## Disassembly

```asm
  130f2:  push {r4, r5, r6, lr}             
  130f4:  mov r2, r0                        
  130f6:  movs r4, #0                       
  130f8:  movs r3, #0                       
  130fa:  movs r5, #0                       
  130fc:  movs r0, #0                       
  130fe:  movw r6, #0x96a                   
  13102:  cmp r1, r6                        
  13104:  bne #0x13108                      
  13106:  nop                               
  13108:  ubfx r5, r1, #5, #3               
  1310c:  and r3, r1, #0x1f                 
  13110:  movs r6, #1                       
  13112:  lsl.w r3, r6, r3                  
  13116:  cmp r5, #1                        
  13118:  bne #0x13120                      
  1311a:  ldrh r6, [r2, #0xc]               
  1311c:  ands r3, r6                       
  1311e:  b #0x1312e                        -> 0x1312e (outside function list)
  13120:  cmp r5, #2                        
  13122:  bne #0x1312a                      
  13124:  ldrh r6, [r2, #0x10]              
  13126:  ands r3, r6                       
  13128:  b #0x1312e                        -> 0x1312e (outside function list)
  1312a:  ldrh r6, [r2, #0x14]              
  1312c:  ands r3, r6                       
  1312e:  asrs r4, r1, #8                   
  13130:  movs r6, #1                       
  13132:  lsl.w r4, r6, r4                  
  13136:  ldrh r6, [r2]                     
  13138:  ands r4, r6                       
  1313a:  cbz r3, #0x13142                  
  1313c:  cbz r4, #0x13142                  
  1313e:  movs r0, #1                       
  13140:  b #0x13144                        -> 0x13144 (outside function list)
```
