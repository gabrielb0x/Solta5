# func_0x2360c

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08002360c) | `0x0002360c` |
| code size | 94 B |
| region | code I (USART3 protocol 0x1e480/0x1e9e0/0x1f600/0x1f6b4, HAL_UART_Transmit 0x23188, motor TIM1 0x22a48-0x22fac, ADC 0x1a31c/0x1e298) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40022000 - peripheral (r5)

## Calls (callees)

- 0x2365c (b, outside function list)
- 0x23670 (bl, outside function list)

## Callers (callers / xrefs)

- `func_0x221e6` (bl @0x0002220e)


## Internal blocks (b/b.w/cbz targets inside the function; loop headers excluded)

- `0x23640..0x23644` (4 B); targets from: 0x2361a
- `0x23644..0x2365c` (24 B); targets from: 0x2363e
- `0x2365c..0x2366a` (14 B); targets from: 0x23636

## Disassembly

```asm
  2360c:  push {r4, r5, r6, lr}             
  2360e:  ldr r5, [pc, #0x5c]               -> peripheral
  23610:  mov r4, r0                        
  23612:  ldr r0, [r5, #0x14]               
  23614:  movs r6, #0                       
  23616:  lsls r0, r0, #0x1a                
  23618:  lsrs r0, r0, #0x1f                
  2361a:  beq #0x23640                      
  2361c:  ldrh r1, [r4, #8]                 
  2361e:  mov r0, r5                        
  23620:  bl #0x23670                       -> 0x23670 (outside function list)
  23624:  ldr r0, [r4]                      
  23626:  ldr r1, [r5, #4]                  
  23628:  lsrs r1, r1, #0x18                
  2362a:  lsls r1, r1, #0x18                
  2362c:  orrs r1, r0                       
  2362e:  str r1, [r5, #4]                  
  23630:  ldrh r0, [r4, #8]                 
  23632:  adds r0, r0, #3                   
  23634:  lsrs r0, r0, #2                   
  23636:  b #0x2365c                        -> 0x2365c (outside function list)
  23638:  ldm r4!, {r1, r2}                 
  2363a:  subs r4, #8                       
  2363c:  tst r1, r2                        
  2363e:  beq #0x23644                      
  23640:  mov r0, r6                        
  23642:  pop {r4, r5, r6, pc}              
  23644:  ldr r1, [r4, #0xc]                
  23646:  adds r2, r1, #4                   
  23648:  str r2, [r4, #0xc]                
  2364a:  ldr r1, [r1]                      
  2364c:  ldr r2, [r5, #8]                  
  2364e:  str r1, [r5, #8]                  
  23650:  ldr r2, [r5]                      
  23652:  movs r1, #0xf0                    
  23654:  lsrs r2, r2, #8                   
  23656:  lsls r2, r2, #8                   
  23658:  orrs r2, r1                       
  2365a:  str r2, [r5]                      
  2365c:  mov r1, r0                        
  2365e:  subs r0, r0, #1                   
  23660:  uxth r0, r0                       
  23662:  cmp r1, #0                        
  23664:  bne #0x23638                      
  23666:  movs r0, #1                       
  23668:  pop {r4, r5, r6, pc}              
  ; --- literal pool @0x2366c (1 words) - OUTSIDE function bounds ---
  2366c:  .word 0x40022000  ; peripheral
```
