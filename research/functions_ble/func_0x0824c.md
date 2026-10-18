# func_0x0824c

| | |
|---|---|
| offset in file | `0x0824c` |
| vaddr (base 0x01800000) | `0x0180824c` |
 | code size | 96 B |
| region | flash driver / OTA code (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x00200164 — RAM (r4)
- 0x00202460 — RAM (r2)
- 0x21600002 - other (r0)
- 0x40051000 - peripheral (r0)

## Calls (callees)

- 0x0161dbb0 (bl, outside function list)
- 0x01807de8 (b, outside function list)
- 0x01808266 (b, outside function list)
- 0x0180829a (b, outside function list)

## Callers (callers / xrefs)

- `func_0x08378` (bl @0x0180837c)

## Disassembly

```asm
  0180824c:  push {r4, lr}                     
  0180824e:  ldr r4, [pc, #0x300]              (RAM)
  01808250:  ldrh.w r1, [r4, #0xa2]            
  01808254:  cbz r0, #0x180825e                
  01808256:  cmp r1, #0                        
  01808258:  beq #0x18082aa                    
  0180825a:  movs r0, #0                       
  0180825c:  b #0x1808266                      -> 0x08266 (outside function list)
  0180825e:  cmp r1, #0                        
  01808260:  bne #0x18082aa                    
  01808262:  mov.w r0, #0x168                  
  01808266:  strh.w r0, [r4, #0xa2]            
  0180826a:  uxth r0, r0                       
  0180826c:  ubfx r1, r0, #0, #0xa             
  01808270:  lsrs r0, r0, #0xa                 
  01808272:  bl #0x161dbb0                     
  01808276:  ldr r0, [pc, #0x2d4]              (peripheral)
  01808278:  ldrh.w r1, [r0, #0x176]           
  0180827c:  ldr r2, [pc, #0x2d4]              (RAM)
  0180827e:  ubfx r1, r1, #0, #0xa             
  01808282:  ldrh r2, [r2, #6]                 
  01808284:  add r1, r2                        
  01808286:  orr r1, r1, #0x800                
  0180828a:  strh.w r1, [r0, #0x24e]           
  0180828e:  ldrh.w r0, [r4, #0xa2]            
  01808292:  cbz r0, #0x1808298                
  01808294:  movs r3, #1                       
  01808296:  b #0x180829a                      -> 0x0829a (outside function list)
  01808298:  movs r3, #0                       
  0180829a:  pop.w {r4, lr}                    
  0180829e:  movs r2, #1                       
  018082a0:  movw r1, #0x43b                   
  018082a4:  ldr r0, [pc, #0x2b0]              
  018082a6:  b.w #0x15f5b92                    
  018082aa:  b #0x1807de8                      -> 0x07de8 (outside function list)
  ; --- literal pool @0x0854c (4 words) - OUTSIDE function bounds ---
  0854c:  .word 0x40051000  ; peripheral
  08550:  .word 0x00200164  ; RAM
  08554:  .word 0x00202460  ; RAM
  08558:  .word 0x21600002
```
