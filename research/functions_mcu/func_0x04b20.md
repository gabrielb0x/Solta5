# func_0x04b20

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080004b20) | `0x00004b20` |
| code size | 150 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40001820 - peripheral (r0)
- 0x40007000 - peripheral (r0)

## Calls (callees)

- 0x04b34 (b, outside function list)
- 0x04b40 (b, outside function list)
- 0x04b88 (b, outside function list)
- 0x04b94 (b, outside function list)
- 0x04ba6 (b, outside function list)
- 0x04bb2 (b, outside function list)
- 0x05268 (bl, outside function list)

## Callers (callers / xrefs)

- (not found in image code)


## Internal blocks (b/b.w/cbz targets inside the function; loop headers excluded)

- `0x04b34..0x04b40` (12 B); targets from: 0x04b28, 0x04b30
- `0x04b40..0x04b88` (72 B); targets from: 0x04b32
- `0x04b88..0x04b94` (12 B); targets from: 0x04b7c, 0x04b84
- `0x04b94..0x04ba6` (18 B); targets from: 0x04b86
- `0x04ba6..0x04bb2` (12 B); targets from: 0x04b9a, 0x04ba2
- `0x04bb2..0x04bb6` (4 B); targets from: 0x04ba4

## Disassembly

```asm
  04b20:  push {lr}                         
  04b22:  movs r2, #0                       
  04b24:  movw r2, #0x2710                  
  04b28:  b #0x4b34                         -> 0x04b34 (outside function list)
  04b2a:  subs r0, r2, #0                   
  04b2c:  sub.w r2, r2, #1                  
  04b30:  bne #0x4b34                       
  04b32:  b #0x4b40                         -> 0x04b40 (outside function list)
  04b34:  ldr r0, [pc, #0x80]               -> peripheral
  04b36:  ldr r0, [r0, #0x10]               
  04b38:  and r0, r0, #2                    
  04b3c:  cmp r0, #2                        
  04b3e:  bne #0x4b2a                       
  04b40:  nop                               
  04b42:  movs r0, #0x64                    
  04b44:  bl #0x5268                        -> 0x05268 (outside function list)
  04b48:  nop                               
  04b4a:  ldr r0, [pc, #0x70]               -> peripheral
  04b4c:  ldr r0, [r0]                      
  04b4e:  bic r0, r0, #0x2000000            
  04b52:  ldr r1, [pc, #0x68]               -> peripheral
  04b54:  str r0, [r1]                      
  04b56:  mov r0, r1                        
  04b58:  ldr r0, [r0]                      
  04b5a:  orr r0, r0, #0x2000000            
  04b5e:  str r0, [r1]                      
  04b60:  nop                               
  04b62:  ldr r0, [pc, #0x54]               -> peripheral
  04b64:  ldr r0, [r0]                      
  04b66:  bic r0, r0, #0x600                
  04b6a:  ldr r1, [pc, #0x4c]               -> peripheral
  04b6c:  str r0, [r1]                      
  04b6e:  mov r0, r1                        
  04b70:  ldr r0, [r0]                      
  04b72:  orr r0, r0, #0x400                
  04b76:  str r0, [r1]                      
  04b78:  movw r2, #0x2710                  
  04b7c:  b #0x4b88                         -> 0x04b88 (outside function list)
  04b7e:  subs r0, r2, #0                   
  04b80:  sub.w r2, r2, #1                  
  04b84:  bne #0x4b88                       
  04b86:  b #0x4b94                         -> 0x04b94 (outside function list)
  04b88:  ldr r0, [pc, #0x2c]               -> peripheral
  04b8a:  ldr r0, [r0, #0x10]               
  04b8c:  and r0, r0, #2                    
  04b90:  cmp r0, #0                        
  04b92:  bne #0x4b7e                       
  04b94:  nop                               
  04b96:  movw r2, #0x2710                  
  04b9a:  b #0x4ba6                         -> 0x04ba6 (outside function list)
  04b9c:  subs r0, r2, #0                   
  04b9e:  sub.w r2, r2, #1                  
  04ba2:  bne #0x4ba6                       
  04ba4:  b #0x4bb2                         -> 0x04bb2 (outside function list)
  04ba6:  ldr r0, [pc, #0x10]               -> peripheral
  04ba8:  ldr r0, [r0, #0x10]               
  04baa:  and r0, r0, #2                    
  04bae:  cmp r0, #2                        
  04bb0:  bne #0x4b9c                       
  04bb2:  nop                               
  04bb4:  pop {pc}                          
  ; --- literal pool @0x04bb8 (2 words) - OUTSIDE function bounds ---
  04bb8:  .word 0x40007000  ; peripheral
  04bbc:  .word 0x40001820  ; peripheral
```
