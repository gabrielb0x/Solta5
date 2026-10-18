# func_0x0bc86

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000bc86) | `0x0000bc86` |
| code size | 56 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- `func_0x085c8` (0x000085c8, bl)
- `func_0x087b0` (0x000087b0, bl)
- 0x0bcbc (b, outside function list)

## Callers (callers / xrefs)

- (not found in image code)


## Disassembly

```asm
  0bc86:  push {r0, r1, r2, r3, r4, lr}     
  0bc88:  mov r0, sp                        
  0bc8a:  bl #0x87b0                        -> func_0x087b0
  0bc8e:  ldrh.w r0, [sp, #0x24]            
  0bc92:  ldrh.w r1, [sp, #0x26]            
  0bc96:  orrs r0, r1                       
  0bc98:  strh.w r0, [sp]                   
  0bc9c:  movs r0, #0                       
  0bc9e:  strb.w r0, [sp, #4]               
  0bca2:  movs r0, #3                       
  0bca4:  str r0, [sp, #8]                  
  0bca6:  movs r0, #1                       
  0bca8:  strb.w r0, [sp, #3]               
  0bcac:  mov r1, sp                        
  0bcae:  ldr r0, [sp, #0x1c]               
  0bcb0:  bl #0x85c8                        -> func_0x085c8
  0bcb4:  pop {r0, r1, r2, r3, r4}          
  0bcb6:  ldr pc, [sp], #0x14               
  0bcba:  nop                               
  0bcbc:  b #0xbcbc                         -> 0x0bcbc (outside function list)
```
