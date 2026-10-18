# func_0x170e0

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800170e0) | `0x000170e0` |
| code size | 76 B |
| region | code G |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x17128 (b, outside function list)
- `func_0x17214` (0x00017214, bl)

## Callers (callers / xrefs)

- `func_0x0ee48` (bl @0x0000ef0e)


## Internal blocks (b/b.w/cbz targets inside the function; loop headers excluded)

- `0x17104..0x1710a` (6 B); targets from: 0x170f6
- `0x1710a..0x17120` (22 B); targets from: 0x17102
- `0x17120..0x17126` (6 B); targets from: 0x17110
- `0x17126..0x17128` (2 B); targets from: 0x1711e
- `0x17128..0x1712c` (4 B); targets from: 0x17108, 0x17124

## Disassembly

```asm
  170e0:  push {r2, r3, r4, r5, r6, lr}     
  170e2:  mov r5, r0                        
  170e4:  mov r6, r1                        
  170e6:  mov r3, sp                        
  170e8:  add r2, sp, #4                    
  170ea:  mov r1, r6                        
  170ec:  mov r0, r5                        
  170ee:  bl #0x17214                       -> func_0x17214
  170f2:  ldr r0, [sp, #4]                  
  170f4:  cmp r0, #0                        
  170f6:  bgt #0x17104                      
  170f8:  ldr r0, [sp, #4]                  
  170fa:  cbnz r0, #0x1710a                 
  170fc:  ldr r0, [sp]                      
  170fe:  cmp.w r0, #-0x80000000            
  17102:  blo #0x1710a                      
  17104:  mvn r4, #0x80000000               
  17108:  b #0x17128                        -> 0x17128 (outside function list)
  1710a:  ldr r0, [sp, #4]                  
  1710c:  cmp.w r0, #-1                     
  17110:  blt #0x17120                      
  17112:  ldr r0, [sp, #4]                  
  17114:  adds r0, r0, #1                   
  17116:  cbnz r0, #0x17126                 
  17118:  ldr r0, [sp]                      
  1711a:  cmp.w r0, #-0x80000000            
  1711e:  bhs #0x17126                      
  17120:  mov.w r4, #-0x80000000            
  17124:  b #0x17128                        -> 0x17128 (outside function list)
  17126:  ldr r4, [sp]                      
  17128:  mov r0, r4                        
  1712a:  pop {r2, r3, r4, r5, r6, pc}      
```
