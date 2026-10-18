# func_0x07a08

| | |
|---|---|
| offset in file | `0x07a08` |
| vaddr (base 0x01800000) | `0x01807a08` |
 | code size | 110 B |
| region | flash driver / OTA code (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x00200820 — RAM (r1)
- 0x00202044 — RAM (r6)
- 0x40051000 - peripheral (r1)

## Calls (callees)

- 0x015f1702 (bl, outside function list)
- 0x017f18a4 (bl, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  01807a08:  push {r4, r5, r6, lr}             
  01807a0a:  ldr r6, [pc, #0x2b8]              (RAM)
  01807a0c:  mov r4, r1                        
  01807a0e:  mov r5, r0                        
  01807a10:  ldrh r0, [r0]                     
  01807a12:  ldrh r1, [r6, #0xc]               
  01807a14:  bics r0, r1                       
  01807a16:  strh r0, [r5]                     
  01807a18:  ldrh r0, [r4]                     
  01807a1a:  ldrh r1, [r6, #0xe]               
  01807a1c:  bics r0, r1                       
  01807a1e:  strh r0, [r4]                     
  01807a20:  ldrh r0, [r5]                     
  01807a22:  lsls r0, r0, #0x16                
  01807a24:  bpl #0x1807a32                    
  01807a26:  bl #0x15f1702                     
  01807a2a:  ldrh r0, [r5]                     
  01807a2c:  bic r0, r0, #0x200                
  01807a30:  strh r0, [r5]                     
  01807a32:  ldrb r0, [r4]                     
  01807a34:  lsls r0, r0, #0x18                
  01807a36:  bpl #0x1807a44                    
  01807a38:  bl #0x17f18a4                     
  01807a3c:  ldrh r0, [r4]                     
  01807a3e:  bic r0, r0, #0x80                 
  01807a42:  strh r0, [r4]                     
  01807a44:  ldrh r0, [r4]                     
  01807a46:  lsls r0, r0, #0x15                
  01807a48:  bpl #0x1807a5a                    
  01807a4a:  ldr r1, [pc, #0x294]              (RAM)
  01807a4c:  movs r0, #5                       
  01807a4e:  ldr r1, [r1]                      
  01807a50:  blx r1                            
  01807a52:  ldrh r0, [r4]                     
  01807a54:  bic r0, r0, #0x400                
  01807a58:  strh r0, [r4]                     
  01807a5a:  ldrh r0, [r5]                     
  01807a5c:  lsls r1, r0, #0x15                
  01807a5e:  bpl #0x1807a72                    
  01807a60:  ldrb r1, [r6, #2]                 
  01807a62:  cmp r1, #1                        
  01807a64:  bne #0x1807a72                    
  01807a66:  ldr r1, [pc, #0x250]              (peripheral)
  01807a68:  ldrh.w r1, [r1, #0xd0]            
  01807a6c:  bic r0, r0, #0x400                
  01807a70:  strh r0, [r5]                     
  01807a72:  movs r0, #0                       
  01807a74:  pop {r4, r5, r6, pc}              
  ; --- literal pool @0x07cb8 (1 words) - OUTSIDE function bounds ---
  07cb8:  .word 0x40051000  ; peripheral
  ; --- literal pool @0x07cc4 (1 words) - OUTSIDE function bounds ---
  07cc4:  .word 0x00202044  ; RAM
  ; --- literal pool @0x07ce0 (1 words) - OUTSIDE function bounds ---
  07ce0:  .word 0x00200820  ; RAM
```
