# func_0x03b42

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080003b42) | `0x00003b42` |
| code size | 64 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x03b6a (b, outside function list)
- 0x03b6e (b, outside function list)
- 0x03b72 (b, outside function list)

## Callers (callers / xrefs)

- `func_0x01ac8` (bl @0x00001ae2)
- `func_0x03f00` (bl @0x00004252)
- `func_0x0df10` (bl @0x0000df76)


## Internal blocks (b/b.w/cbz targets inside the function; loop headers excluded)

- `0x03b6a..0x03b6e` (4 B); targets from: 0x03b66
- `0x03b6e..0x03b72` (4 B); targets from: 0x03b56
- `0x03b72..0x03b82` (16 B); targets from: 0x03b4c

## Disassembly

```asm
  03b42:  push {r4, r5, lr}                 
  03b44:  mov r2, r0                        
  03b46:  mov r4, r1                        
  03b48:  movw r1, #0xffff                  
  03b4c:  b #0x3b72                         -> 0x03b72 (outside function list)
  03b4e:  ldrb r0, [r2], #1                 
  03b52:  eors r1, r0                       
  03b54:  movs r3, #0                       
  03b56:  b #0x3b6e                         -> 0x03b6e (outside function list)
  03b58:  and r0, r1, #1                    
  03b5c:  cbz r0, #0x3b68                   
  03b5e:  movw r0, #0xa001                  
  03b62:  eor.w r1, r0, r1, asr #1          
  03b66:  b #0x3b6a                         -> 0x03b6a (outside function list)
  03b68:  asrs r1, r1, #1                   
  03b6a:  adds r0, r3, #1                   
  03b6c:  uxtb r3, r0                       
  03b6e:  cmp r3, #8                        
  03b70:  blt #0x3b58                       
  03b72:  subs r0, r4, #0                   
  03b74:  sub.w r5, r4, #1                  
  03b78:  uxth r4, r5                       
  03b7a:  bne #0x3b4e                       
  03b7c:  mvns r0, r1                       
  03b7e:  uxth r0, r0                       
  03b80:  pop {r4, r5, pc}                  
```
