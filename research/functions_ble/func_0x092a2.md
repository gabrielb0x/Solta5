# func_0x092a2

| | |
|---|---|
| offset in file | `0x092a2` |
| vaddr (base 0x01800000) | `0x018092a2` |
 | code size | 42 B |
| region | flash driver / OTA code (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40051000 - peripheral (r1)

## Calls (callees)

- 0x01809294 (b, outside function list)
- 0x01809294 (bl, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  018092a2:  push {lr}                         
  018092a4:  mov r3, r0                        
  018092a6:  movs r0, #0                       
  018092a8:  bl #0x1809294                     -> 0x09294 (outside function list)
  018092ac:  ldr r1, [pc, #0xcc]               (peripheral)
  018092ae:  ldrh.w r2, [r1, #0x284]           
  018092b2:  orr r2, r2, #1                    
  018092b6:  strh.w r2, [r1, #0x284]           
  018092ba:  ldrh r2, [r1, #0xda]!             
  018092be:  bfi r2, r3, #0, #6                
  018092c2:  strh r2, [r1]                     
  018092c4:  movs r0, #1                       
  018092c6:  ldr lr, [sp], #4                  
  018092ca:  b #0x1809294                      -> 0x09294 (outside function list)
  ; --- literal pool @0x0937c (1 words) - OUTSIDE function bounds ---
  0937c:  .word 0x40051000  ; peripheral
```
