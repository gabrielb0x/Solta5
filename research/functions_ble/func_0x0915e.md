# func_0x0915e

| | |
|---|---|
| offset in file | `0x0915e` |
| vaddr (base 0x01800000) | `0x0180915e` |
 | code size | 40 B |
| region | flash driver / OTA code (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x0162f480 (bl, outside function list)
- 0x01808cbc (b, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  0180915e:  push {r4, lr}                     
  01809160:  ldr r1, [r0, #0x14]               
  01809162:  mov r4, r2                        
  01809164:  lsrs r2, r1, #0x18                
  01809166:  beq #0x1809182                    
  01809168:  ldr r2, [r0, #0x18]               
  0180916a:  lsrs r2, r2, #0x18                
  0180916c:  cmp.w r2, r1, lsr #24             
  01809170:  blo #0x1809182                    
  01809172:  mov r1, r0                        
  01809174:  movs r2, #0                       
  01809176:  movs r0, #0x43                    
  01809178:  bl #0x162f480                     
  0180917c:  movs r0, #1                       
  0180917e:  strb r0, [r4]                     
  01809180:  b #0x1808cbc                      -> 0x08cbc (outside function list)
  01809182:  movs r0, #0                       
  01809184:  b #0x1808cbc                      -> 0x08cbc (outside function list)
```
