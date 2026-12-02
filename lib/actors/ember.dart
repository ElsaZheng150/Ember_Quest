import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../ember_quest.dart';
import 'package:flame/collisions.dart';
import '../objects/ground_block.dart';
import '../objects/platform_block.dart';
import 'package:flame/effects.dart';
import '../objects/star.dart';
import '../objects/power_up.dart';
import 'fireball.dart';
import 'water_enemy.dart';

class EmberPlayer extends SpriteAnimationComponent
    with KeyboardHandler, CollisionCallbacks, HasGameReference<EmberQuestGame> {

  int horizontalDirection = 0;
  final Vector2 velocity = Vector2.zero();
  final double moveSpeed = 200;
  final Vector2 fromAbove = Vector2(0, -1);
  bool isOnGround = false;
  final double gravity = 15;
  final double jumpSpeed = 600;
  final double terminalVelocity = 150;
  bool hasJumped = false;
  bool hitByEnemy = false;

  //Power-up state. Times are in seconds.
  static const double powerUpDuration = 15;
  //Flicker begins when this many seconds are left.
  static const double flickerWhenBelow = 3;
  double powerUpTimeLeft = 0;
  bool get isPoweredUp => powerUpTimeLeft > 0;
  bool _showPowerLook = false;

  //Shooting state.
  static const double shootCooldown = 0.35;
  double _shootTimer = 0;

  EmberPlayer({
    required super.position,
  }) : super(size: Vector2.all(64), anchor: Anchor.center); //end of constructor

  @override
  bool onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    horizontalDirection = 0;
    horizontalDirection += (keysPressed.contains(LogicalKeyboardKey.keyA) ||
        keysPressed.contains(LogicalKeyboardKey.arrowLeft))
        ? -1
        : 0;
    horizontalDirection += (keysPressed.contains(LogicalKeyboardKey.keyD) ||
        keysPressed.contains(LogicalKeyboardKey.arrowRight))
        ? 1
        : 0;
    hasJumped = keysPressed.contains(LogicalKeyboardKey.space);
    //Shoot a fireball when F is pressed.
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.keyF) {
      shoot();
    }//end of if
    return true;
  }//end of onKeyEvent

  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    if (other is GroundBlock || other is PlatformBlock) {
      if (intersectionPoints.length == 2) {
        // Calculate the collision normal and separation distance.
        final mid = (intersectionPoints.elementAt(0) +
            intersectionPoints.elementAt(1)) / 2;

        final collisionNormal = absoluteCenter - mid;
        final separationDistance = (size.x / 2) - collisionNormal.length;
        collisionNormal.normalize();

        // If collision normal is almost upwards,
        // ember must be on ground.
        if (fromAbove.dot(collisionNormal) > 0.9) {
          isOnGround = true;
        }//end of if

        // Resolve collision by moving ember along
        // collision normal by separation distance.
        position += collisionNormal.scaled(separationDistance);
      }//end of if
    }//end of if

    super.onCollision(intersectionPoints, other);

    //Collect the star and add to the score.
    if (other is Star) {
      other.removeFromParent();
      game.starsCollected++;
    }//end of if

    //Collect the power up and start (or restart) the timer.
    if (other is PowerUp) {
      other.removeFromParent();
      powerUpTimeLeft = powerUpDuration;
    }//end of if

    //While powered up ember pops the drop and earns a point,
    //otherwise she gets hurt.
    if (other is WaterEnemy && !other.isPopped) {
      if (isPoweredUp) {
        other.pop();
        game.starsCollected++;
      }//end of if
      else {
        hit();
      }//end of else
    }//end of if
  }//end of onCollision

  void shoot() {
    //Do not shoot while cooling down or when the game is over.
    if (_shootTimer > 0 || game.health <= 0) return;
    _shootTimer = shootCooldown;
    //A negative x scale means ember is facing left.
    final facing = scale.x < 0 ? -1 : 1;
    //Start the fireball just in front of ember.
    game.world.add(
      Fireball(
        position: position + Vector2(facing * 40.0, 0),
        direction: facing,
      ),
    );
  }//end of shoot

  void _updatePowerUp(double dt) {
    //Count down the power up timer.
    if (powerUpTimeLeft > 0) {
      powerUpTimeLeft = (powerUpTimeLeft - dt).clamp(0.0, powerUpDuration).toDouble();
    }//end of if

    //While time is running out, switch the look on and off about 8 times a second.
    final flickerOff = powerUpTimeLeft < flickerWhenBelow &&
        (powerUpTimeLeft * 8).floor().isOdd;
    _showPowerLook = isPoweredUp && !flickerOff;

    //Tint ember gold while powered up. Null removes the tint.
    paint.colorFilter = _showPowerLook
        ? const ColorFilter.mode(Color(0xFFFFD54F), BlendMode.srcATop)
        : null;
  }//end of _updatePowerUp

  @override
  void render(Canvas canvas) {
    if (_showPowerLook) {
      //Draw a soft glowing aura behind ember.
      canvas.drawCircle(
        Offset(size.x / 2, size.y / 2),
        size.x * 0.7,
        Paint()
          ..color = const Color(0x66FFB300)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
    }//end of if
    super.render(canvas);
  }//end of render

  // This method runs an opacity effect on ember
// to make it blink.
  void hit() {
    if (!hitByEnemy) {
      game.health--;
      hitByEnemy = true;
    }
    add(
      OpacityEffect.fadeOut(
        EffectController(
          alternate: true,
          duration: 0.1,
          repeatCount: 5,
        ),
      )..onComplete = () {
        hitByEnemy = false;
      },
    );
  }//end of hit

  @override
  void update(double dt) {
    //Update the power up timer and look.
    _updatePowerUp(dt);
    //Count down the shooting cooldown.
    if (_shootTimer > 0) _shootTimer -= dt;
    velocity.x = horizontalDirection * moveSpeed;
    position += velocity * dt;
    super.update(dt);
    if (horizontalDirection < 0 && scale.x > 0) {
      flipHorizontally();
    }//end of if
    else if (horizontalDirection > 0 && scale.x < 0) {
      flipHorizontally();
    }//end of else if

    //Apply basic gravity
    velocity.y += gravity;
    //Determine if ember has jumped
    if (hasJumped) {
      if (isOnGround) {
        velocity.y = -jumpSpeed;
        isOnGround = false;
      }//end of inner inf
      hasJumped = false;
    }//end of if
    //Prevent ember from jumping to crazy fast as well as descending too fast and
    //crashing through the ground or a platform.
    velocity.y = velocity.y.clamp(-jumpSpeed, terminalVelocity);

    game.objectSpeed = 0;
    //Prevent ember from going backwards at screen edge.
    if (position.x - 36 <= 0 && horizontalDirection < 0) {
      velocity.x = 0;
    }//end of if
    //Prevent ember from going beyond half screen.
    if (position.x + 64 >= game.size.x / 2 && horizontalDirection > 0) {
      velocity.x = 0;
      game.objectSpeed = -moveSpeed;
    }//end of if

    position += velocity * dt;
    super.update(dt);

    //If ember fell in pit, then game over.
    if (position.y > game.size.y + size.y) {
      game.health = 0;
    }//end of if
    if (game.health <= 0) {
      removeFromParent();
    }//end of if
  }//end of update

  @override
  void onLoad() {
    animation = SpriteAnimation.fromFrameData(
      game.images.fromCache('ember.png'),
      SpriteAnimationData.sequenced(
        amount: 4,
        textureSize: Vector2.all(16),
        stepTime: 0.12,
      ),
    );
    add(CircleHitbox());
  }//end of onLoad
}//end of EmberPlayer